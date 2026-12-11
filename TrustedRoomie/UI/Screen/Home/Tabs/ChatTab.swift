//
//  ChatTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pestaña principal de mensajes y conversaciones activas dentro del Home.
/// Equivalente en SwiftUI al composable `ChatTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct ChatTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var vm = ChatViewModel()

   

    public var body: some View {
        ChatTabContent(chatRooms: vm.chatRooms)
    }
}

/// Contenido visual de la pestaña de mensajes con encabezado y lista de tarjetas de conversación.
/// Equivalente en SwiftUI al composable `ChatTabContent` de Jetpack Compose.
public struct ChatTabContent: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    public var chatRooms : [Chat] = []
    
    
    
    public init(
        chatRooms : [Chat]
    ) {
        self.chatRooms = chatRooms
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(self.chatRooms, id: \.self) { item in
                        ChatTenantConversationCard(
                            onTap: {
                                router?.navigate(to: HomeRoute.Messages())
                            }
                        )
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .screenFrame()
        .bg()
        
    }
}
