import SwiftUI

public enum HomeRoute: Hashable, Identifiable {
    case Home(title: String = "")
    case ListingDetails(id: String = "", listing: ListingWithProperty)
    /// Para cuando solo se conoce el id, como al abrir un aviso.
    case ListingById(id: String)
    case Chats
    case Messages(chatId: String)
    case ProfilePublishPlace(title: String = "Publicar anuncio", subtitle: String = "Los cambios se reflejan al momento")
    case LeaveRequest(title: String = "Solicitar salida")
    case RateRoomie(title: String = "Dejar reseña", subtitle: String = "Reseña del inquilino")
    case SendInvite(title: String = "Enviar invitación", subtitle: String = "Confirma los acuerdos antes de enviarla")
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
        case .LeaveRequest:
            return "LeaveRequest"
        case .RateRoomie:
            return "RateRoomie"
        case .SendInvite:
            return "SendInvite"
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
            case .LeaveRequest(let title):
                LeaveRequest().screenSetup(config: ScreenConfig(title: title))
            case .RateRoomie(let title, let subtitle):
                RateRoomie().screenSetup(config: ScreenConfig(title: title, subtitle: subtitle))
            case .SendInvite(let title, let subtitle):
                SendInvite().screenSetup(config: ScreenConfig(title: title, subtitle: subtitle))
            case .NotificationRoute:
                NotificationsTab().notificationsToolbar()
            }
        }
    }
}
