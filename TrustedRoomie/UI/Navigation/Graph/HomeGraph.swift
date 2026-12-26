import SwiftUI

public enum HomeRoute: Hashable, Identifiable {
    case Home(title: String = "")
    case ListingDetails(id: String = "", listing: ListingWithProperty)
    /// Para cuando solo se conoce el id, como al abrir un aviso.
    case ListingById(id: String)
    case Chats
    case Messages(chatId: String)
    case ProfilePublishPlace(title: String = L10n.string("listing.publish.edit_title"), subtitle: String = L10n.string("listing.publish.edit_subtitle"))
    case EditListing(id: String)
    case ManageListings
    case LeaveRequest(title: String = L10n.string("roomies.chip.request_exit"))
    case RateRoomie(title: String = L10n.string("roomies.rate.screen_title"), subtitle: String = L10n.string("roomies.rate.screen_subtitle"))
    case SendInvite(chat: ChatSummary, listing: ListingWithProperty)
    case InvitationDetail(id: String)
    case NotificationRoute

    public var id: String {
        switch self {
        case .Home:
            return "Home"
        case .ListingDetails:
            return "ListingDetails"
        case .ListingById:
            return "ListingById"
        case .Chats:
            return "Chats"
        case .Messages:
            return "Messages"
        case .ProfilePublishPlace:
            return "ProfilePublishPlace"
        case .EditListing:
            return "EditListing"
        case .ManageListings:
            return "ManageListings"
        case .LeaveRequest:
            return "LeaveRequest"
        case .RateRoomie:
            return "RateRoomie"
        case .SendInvite:
            return "SendInvite"
        case .InvitationDetail:
            return "InvitationDetail"
        case .NotificationRoute:
            return "NotificationRoute"
        }
    }
}

public extension View {
    /// Grafo de navegación para las pantallas del módulo Home y flujos de detalles/mensajes.
    func HomeGraph() -> some View {
        navigationDestination(for: HomeRoute.self) { route in
            switch route {
            case .Home:
                HomeScreen()//.bg() 
            case .ListingDetails(let id, let listing):
                ListingDetailScreen(id: id, listing: listing)
            case .ListingById(let id):
                ListingLoaderScreen(id: id).id(id)
            case .Chats:
                ChatTab().header(title: L10n.string("chats.title"))
            case .Messages(let chatId):
                // Con `id`, otra conversación nunca hereda los mensajes de la anterior.
                MessageScreen(chatId: chatId).id(chatId)
            case .ProfilePublishPlace(let title, let subtitle):
                ListingCreateEditScreen(title: title, subTitle: subtitle, mode: .create)
            case .EditListing(let id):
                ListingCreateEditScreen(title: L10n.string("listing.edit.title"), mode: .edit, listingId: id)
            case .ManageListings:
                ManageListingScreen()
            case .LeaveRequest(let title):
                LeaveRequest().screenSetup(config: ScreenConfig(title: title))
            case .RateRoomie(let title, let subtitle):
                RateRoomie().screenSetup(config: ScreenConfig(title: title, subtitle: subtitle))
            case .SendInvite(let chat, let listing):
                SendInvite(chat: chat, listing: listing).header(
                    title: L10n.string("roomies.invite.submit"),
                    subtitle: L10n.string("roomies.invite.screen_subtitle")
                )
            case .InvitationDetail(let id):
                InvitationScreen(id: id).id(id)
            case .NotificationRoute:
                NotificationsTab().notificationsToolbar()
            }
        }
    }
}
