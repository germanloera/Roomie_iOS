//
//  AgendaTests.swift
//  TrustedRoomieTests
//

import Foundation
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
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: 20, minute: 30)))

        #expect(await vm.addEvent(title: "  Cena ", date: date))
        #expect(server.writes == ["event p ana Cena 2027-01-05 20:30"])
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
