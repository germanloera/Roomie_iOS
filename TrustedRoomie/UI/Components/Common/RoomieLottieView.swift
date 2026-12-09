//
//  RoomieLottieView.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import Lottie
import SwiftUI
import UIKit

/// Origen de datos compatible para cargar animaciones Lottie en la aplicación.
public enum RoomieLottieSource: Hashable, @unchecked Sendable {
    /// Carga una animación `.json` desde un `Bundle` (por defecto `.main`).
    case named(String, bundle: Bundle = .main, subdirectory: String? = nil)
    /// Carga un archivo `.lottie` (dotLottie) desde un `Bundle` (por defecto `.main`).
    case dotLottie(String, bundle: Bundle = .main, subdirectory: String? = nil)
    /// Carga una animación `.json` o `.lottie` desde una URL remota.
    case url(URL)
}

/// Componente reutilizable en SwiftUI para reproducir animaciones Lottie (`.json`, `.lottie` o URL remota).
@MainActor
public struct RoomieLottieView<Placeholder: View>: View {
    private let source: RoomieLottieSource
    private let playbackMode: LottiePlaybackMode
    private let speed: CGFloat
    private let contentMode: UIView.ContentMode
    private let renderingEngine: RenderingEngineOption
    private let onFinish: ((Bool) -> Void)?
    private let placeholder: Placeholder

    public init(
        source: RoomieLottieSource,
        playbackMode: LottiePlaybackMode,
        speed: CGFloat = 1.0,
        contentMode: UIView.ContentMode = .scaleAspectFit,
        renderingEngine: RenderingEngineOption = .automatic,
        onFinish: ((Bool) -> Void)? = nil,
        @ViewBuilder placeholder: () -> Placeholder
    ) {
        self.source = source
        self.playbackMode = playbackMode
        self.speed = speed
        self.contentMode = contentMode
        self.renderingEngine = renderingEngine
        self.onFinish = onFinish
        self.placeholder = placeholder()
    }

    public init(
        source: RoomieLottieSource,
        loopMode: LottieLoopMode = .loop,
        isPlaying: Bool = true,
        speed: CGFloat = 1.0,
        contentMode: UIView.ContentMode = .scaleAspectFit,
        renderingEngine: RenderingEngineOption = .automatic,
        onFinish: ((Bool) -> Void)? = nil,
        @ViewBuilder placeholder: () -> Placeholder
    ) {
        let mode: LottiePlaybackMode = isPlaying
            ? .playing(.fromProgress(0, toProgress: 1, loopMode: loopMode))
            : .paused(at: .currentFrame)
        self.init(
            source: source,
            playbackMode: mode,
            speed: speed,
            contentMode: contentMode,
            renderingEngine: renderingEngine,
            onFinish: onFinish,
            placeholder: placeholder
        )
    }

    public var body: some View {
        lottieContent
            .id(source)
    }

    @ViewBuilder
    private var lottieContent: some View {
        switch source {
        case .named(let name, let bundle, let subdirectory):
            configuredLottieView(
                LottieView(
                    animation: LottieAnimation.named(
                        name,
                        bundle: bundle,
                        subdirectory: subdirectory
                    )
                )
            )

        case .dotLottie(let name, let bundle, let subdirectory):
            configuredLottieView(
                LottieView {
                    try await DotLottieFile.named(
                        name,
                        bundle: bundle,
                        subdirectory: subdirectory
                    )
                } placeholder: {
                    placeholder
                }
            )

        case .url(let url):
            if url.pathExtension.lowercased() == "lottie" {
                configuredLottieView(
                    LottieView {
                        try await DotLottieFile.loadedFrom(url: url)
                    } placeholder: {
                        placeholder
                    }
                )
            } else {
                configuredLottieView(
                    LottieView {
                        await LottieAnimation.loadedFrom(url: url)
                    } placeholder: {
                        placeholder
                    }
                )
            }
        }
    }

    private func configuredLottieView<Content: View>(
        _ view: LottieView<Content>
    ) -> some View {
        view
            .resizable()
            .playbackMode(playbackMode)
            .animationSpeed(speed)
            .configuration(LottieConfiguration(renderingEngine: renderingEngine))
            .configure(\.contentMode, to: contentMode)
            .animationDidFinish { completed in
                onFinish?(completed)
            }
    }
}

public extension RoomieLottieView where Placeholder == EmptyView {
    /// Inicializador de conveniencia sin placeholder explícito para animaciones locales o remotas.
    init(
        _ name: String,
        bundle: Bundle = .main,
        subdirectory: String? = nil,
        loopMode: LottieLoopMode = .loop,
        isPlaying: Bool = true,
        speed: CGFloat = 1.0,
        contentMode: UIView.ContentMode = .scaleAspectFit,
        renderingEngine: RenderingEngineOption = .automatic,
        onFinish: ((Bool) -> Void)? = nil
    ) {
        self.init(
            source: .named(name, bundle: bundle, subdirectory: subdirectory),
            loopMode: loopMode,
            isPlaying: isPlaying,
            speed: speed,
            contentMode: contentMode,
            renderingEngine: renderingEngine,
            onFinish: onFinish,
            placeholder: { EmptyView() }
        )
    }

    init(
        source: RoomieLottieSource,
        playbackMode: LottiePlaybackMode,
        speed: CGFloat = 1.0,
        contentMode: UIView.ContentMode = .scaleAspectFit,
        renderingEngine: RenderingEngineOption = .automatic,
        onFinish: ((Bool) -> Void)? = nil
    ) {
        self.init(
            source: source,
            playbackMode: playbackMode,
            speed: speed,
            contentMode: contentMode,
            renderingEngine: renderingEngine,
            onFinish: onFinish,
            placeholder: { EmptyView() }
        )
    }

    init(
        source: RoomieLottieSource,
        loopMode: LottieLoopMode = .loop,
        isPlaying: Bool = true,
        speed: CGFloat = 1.0,
        contentMode: UIView.ContentMode = .scaleAspectFit,
        renderingEngine: RenderingEngineOption = .automatic,
        onFinish: ((Bool) -> Void)? = nil
    ) {
        self.init(
            source: source,
            loopMode: loopMode,
            isPlaying: isPlaying,
            speed: speed,
            contentMode: contentMode,
            renderingEngine: renderingEngine,
            onFinish: onFinish,
            placeholder: { EmptyView() }
        )
    }
}

#Preview {
    VStack(spacing: 16) {
        RoomieLottieView("loading_animation")
            .frame(width: 120, height: 120)

        Text("Soporte para Lottie")
            .roomieFont(.bodyMedium)
            .foregroundStyle(Color.roomie.ink)
    }
    .padding()
    .roomieBackground()
}
