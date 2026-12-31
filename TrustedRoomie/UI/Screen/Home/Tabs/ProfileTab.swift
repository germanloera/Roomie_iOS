//
//  ProfileTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import Observation
import SwiftUI

/// Pestaña de perfil en el TabView principal del Home.
public struct ProfileTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var startupViewmodel = StartupViewModel()

    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }

    public var body: some View {
        Group {
            if case .loading = startupViewmodel.session {
                // La sesión llega un instante después de crear la pestaña.
                Color.clear
            } else if startupViewmodel.userRole == .new {
                VStack(spacing: 0) {
                    Text("navigation.tab.profile")
                        .roomieFont(.title)
                        .foregroundStyle(Color.roomie.ink)
                        .accessibilityAddTraits(.isHeader)
                        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)

                    // Con letra grande en horizontal no cabe: se desplaza en vez de recortarse.
                    ScrollView { ProfileEmptyState() }
                        .defaultScrollAnchor(.center, for: .alignment)
                        .scrollBounceBehavior(.basedOnSize)
                }
            } else {
                VStack(spacing: 0) {
                    // REGISTERED ya tiene el acceso a Configuración en su barra de navegación.
                    if id == HomeTabsTenantLeaseholder.profile.id {
                        HomeTabHeader(id: id)
                    }
                    ProfileSessionStartedState()
                }
            }
            
        }
    }
}

#Preview {
    ProfileTab()
        .environment(NavigationRouter())
}
