//
//  AgendaTests.swift
//  TrustedRoomieTests
//

import Foundation
import Observation
import Testing
@testable import TrustedRoomie

@MainActor
struct AgendaTests {
    private let server = FakeSupabaseRepository()

    private func makeAgenda() async -> AgendaViewModel {
        server.occupancy = HouseOccupant(id: "o", propertyId: "p", userId: "ana")
        server.tasks = [HouseTask(id: "1", title: "Basura")]
        let vm = AgendaViewModel(repository: server)
        // Auth entrega el UUID en mayúsculas.
        await vm.load(userId: "ANA")
        return vm
    }

    @Test func savesTheEventInTheFormatOfTheDatabase() async throws {
        let vm = await makeAgenda()
        // Cada valor trae lo que no le toca: la hora de `date` y el día de `time` no cuentan.
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2099, month: 1, day: 5, hour: 23, minute: 59)))
        let time = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 1, hour: 20, minute: 30)))

        #expect(await vm.addEvent(title: "  Cena ", date: date, time: time))
        #expect(server.writes == ["event p ana Cena 2099-01-05 20:30"])
    }

    @Test func eventsStartToday() async {
        let vm = await makeAgenda()

        #expect(await !vm.addEvent(title: "Cena", date: .now.addingTimeInterval(-86_400 * 2), time: .now))
        #expect(server.writes.isEmpty)
        #expect(await vm.addEvent(title: "Cena", date: .now, time: .now))
    }

    @Test func formDatesAreCheckedAgainWhenTheDayChanges() async {
        await confirmation { changed in
            withObservationTracking { #expect(Date.now.isTodayOrLater) } onChange: { changed() }
            NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        }
        #expect(!Date.now.addingTimeInterval(-86_400 * 2).isTodayOrLater)
    }

    @Test func rejectsTitlesTheDatabaseWouldReject() async {
        let vm = await makeAgenda()

        #expect(await !vm.addTask(title: " \n", assigneeId: "ana"))
        #expect(await !vm.addTask(title: String(repeating: "a", count: 151), assigneeId: "ana"))
        #expect(server.writes.isEmpty)
    }

    @Test func completingMovesTheTaskAndAFailureLeavesItWhereItWas() async throws {
        let vm = await makeAgenda()
        let task = try #require(vm.house.tasks.first)

        server.failingWrite = "done"
        await vm.setDone(task, true)
        #expect(vm.house.tasks.map(\.id) == ["1"])
        #expect(vm.errorMessage != nil)

        server.failingWrite = nil
        await vm.setDone(task, true)
        #expect(vm.house.tasks.isEmpty)
        #expect(vm.house.completedTasks.map(\.id) == ["1"])
    }

    @Test func theTaskChangesAtOnceAndASecondTapIsIgnored() async throws {
        let vm = await makeAgenda()
        let task = try #require(vm.house.tasks.first)
        var shownWhileSaving: Bool?
        server.whileSaving = {
            shownWhileSaving = vm.house.tasks.first?.done
            await vm.setDone(task, false)
        }

        await vm.setDone(task, true)
        #expect(shownWhileSaving == true)
        #expect(server.writes == ["done 1 true"])

        server.whileSaving = nil
        await vm.setDone(try #require(vm.house.completedTasks.first), false)
        #expect(server.writes == ["done 1 true", "done 1 false"])
        #expect(vm.house.tasks.map(\.id) == ["1"])
    }

    @Test func aFailureUnticksTheTask() async throws {
        let vm = await makeAgenda()
        server.failingWrite = "done"
        await vm.setDone(try #require(vm.house.tasks.first), true)
        #expect(vm.house.tasks.first?.done == false)
    }

    @Test func anotherTaskCanBeTickedWhileOneIsSaving() async {
        let vm = await makeAgenda()
        server.tasks.append(HouseTask(id: "2", title: "Platos"))
        await vm.load(userId: "ana")
        let (first, second) = (vm.house.tasks[0], vm.house.tasks[1])
        server.whileSaving = { [server] in
            server.whileSaving = nil
            await vm.setDone(second, true)
            // La primera sigue guardándose: no se recarga ni se desmarca.
            #expect(vm.house.tasks.map(\.done) == [true, true])
        }

        await vm.setDone(first, true)
        #expect(vm.house.completedTasks.map(\.id) == ["1", "2"])
    }

    @Test func ownTasksComeFirst() async {
        let vm = await makeAgenda()
        server.tasks = [
            HouseTask(id: "1", assignedToUserId: "luis"),
            HouseTask(id: "2", assignedToUserId: "ana")
        ]
        await vm.load(userId: "ANA")
        #expect(vm.pendingTasks.map(\.id) == ["2", "1"])
    }

    @Test func aHostWithoutOccupancySeesTheHouseOfTheirListing() async {
        server.currentListing = Listing(id: "l", propertyId: "p")
        let vm = AgendaViewModel(repository: server)
        await vm.load(userId: "ana")
        #expect(vm.house.propertyId == "p")
    }

    @Test func withoutAHouseNothingIsSaved() async {
        let vm = AgendaViewModel(repository: server)
        await vm.load(userId: "ana")

        #expect(vm.hasLoaded)
        #expect(await !vm.addTask(title: "Basura", assigneeId: "ana"))
        #expect(server.writes.isEmpty)
    }

    @Test func showsOldFreeTextTimesAsTheyAre() {
        #expect("8:00 pm".shortTime == "8:00 pm")
        #expect("".shortTime == "")
        #expect("20:30".shortTime.contains("30"))
    }

    @Test func averagesTheReviews() {
        let vm = ProfileViewModel(supabaseRepository: server, authRepository: FakeAuthRepository())
        #expect(vm.averageRating == nil)
        vm.reviews = [Review(id: "1", stars: 5), Review(id: "2", stars: 4)]
        #expect(vm.averageRating == 4.5)
    }
}
