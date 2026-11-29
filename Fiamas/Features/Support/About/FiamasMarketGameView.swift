import SwiftUI
import UIKit

// MARK: - Modelos del Juego

private struct ProduceType {
    let emoji: String
    let name: String
    let points: Int
    let glowColor: Color
    let isPowerUp: Bool
}

private struct FallingProduce: Identifiable {
    let id = UUID()
    let type: ProduceType
    var x: CGFloat
    var y: CGFloat
    var speed: CGFloat
    var rotation: Double
    var rotationSpeed: Double
}

private struct FloatingTextItem: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    var x: CGFloat
    var y: CGFloat
    var opacity: Double = 1.0
}

// MARK: - Vista Principal del Juego (Easter Egg)

struct FiamasMarketGameView: View {
    @Environment(\.dismiss) private var dismiss

    // Catálogo de frutas y verduras
    private static let catalog: [ProduceType] = [
        ProduceType(emoji: "🍎", name: "Manzana", points: 10, glowColor: .red, isPowerUp: false),
        ProduceType(emoji: "🍌", name: "Plátano", points: 10, glowColor: .yellow, isPowerUp: false),
        ProduceType(emoji: "🍊", name: "Naranja", points: 10, glowColor: .orange, isPowerUp: false),
        ProduceType(emoji: "🍓", name: "Fresa", points: 15, glowColor: .pink, isPowerUp: false),
        ProduceType(emoji: "🍇", name: "Uvas", points: 15, glowColor: .purple, isPowerUp: false),
        ProduceType(emoji: "🍉", name: "Sandía", points: 20, glowColor: .green, isPowerUp: false),
        ProduceType(emoji: "🥕", name: "Zanahoria", points: 10, glowColor: .orange, isPowerUp: false),
        ProduceType(emoji: "🥦", name: "Brócoli", points: 15, glowColor: .green, isPowerUp: false),
        ProduceType(emoji: "🍅", name: "Tomate", points: 10, glowColor: .red, isPowerUp: false),
        ProduceType(emoji: "🌽", name: "Choclo", points: 15, glowColor: .yellow, isPowerUp: false),
        ProduceType(emoji: "🥑", name: "Palta", points: 20, glowColor: .mint, isPowerUp: false),
        ProduceType(emoji: "🍍", name: "Piña", points: 25, glowColor: .yellow, isPowerUp: false)
    ]

    private static let powerUpItem = ProduceType(
        emoji: "⭐",
        name: "Súper Carrito",
        points: 30,
        glowColor: .cyan,
        isPowerUp: true
    )

    // Configuración base
    private let itemSize: CGFloat = 44
    private let baseCartWidth: CGFloat = 104
    private let expandedCartWidth: CGFloat = 160
    private let cartHeight: CGFloat = 54
    private let highScoreKey = "FiamasMarketHighScore"

    // Estado del juego
    @State private var score: Int = 0
    @State private var highScore: Int = UserDefaults.standard.integer(forKey: "FiamasMarketHighScore")
    @State private var lives: Int = 3
    @State private var currentLevel: Int = 1
    @State private var caughtCount: Int = 0

    @State private var isPlaying: Bool = false
    @State private var isGameOver: Bool = false
    @State private var isPausedBetweenLevels: Bool = false

    @State private var cartX: CGFloat = 0
    @State private var cartWidth: CGFloat = 104
    @State private var isCartExpanded: Bool = false
    @State private var cartBounceScale: CGFloat = 1.0
    @State private var hudScorePulse: CGFloat = 1.0
    @State private var livesShakeOffset: CGFloat = 0

    @State private var fallingItems: [FallingProduce] = []
    @State private var floatingTexts: [FloatingTextItem] = []
    @State private var bannerTitle: String = "¡Lluvia en la Bodega! 🛒"
    @State private var bannerSubtitle: String = "Arrastra el carrito para recolectar frutas y verduras.\nSi dejas caer 3, pierdes.\n\nToca para comenzar"
    @State private var showBanner: Bool = true

    @State private var playAreaSize: CGSize = .zero
    @State private var lastUpdateTime: Date = .now
    @State private var timeSinceLastSpawn: TimeInterval = 0
    @State private var powerUpRemainingTime: TimeInterval = 0

    // Timer de 60 FPS
    private let gameTimer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    // Parámetros dinámicos por nivel
    private var levelTargetCount: Int {
        switch currentLevel {
        case 1: return 10
        case 2: return 22
        case 3: return 36
        case 4: return 52
        default: return 52 + (currentLevel - 4) * 20
        }
    }

    private var levelName: String {
        switch currentLevel {
        case 1: return "Compras del Día"
        case 2: return "Hora Punta"
        case 3: return "Lluvia de Ofertas"
        case 4: return "Súper Abastecimiento"
        default: return "Maestro Fiamas"
        }
    }

    private var fallSpeedRange: ClosedRange<CGFloat> {
        let multiplier = 1.0 + CGFloat(currentLevel - 1) * 0.22
        return (175 * multiplier)...(250 * multiplier)
    }

    private var spawnInterval: TimeInterval {
        max(0.38, 1.08 - Double(currentLevel - 1) * 0.14)
    }

    var body: some View {
        ZStack {
            // Fondo estilo arcade nocturno
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.09, blue: 0.16),
                    Color(red: 0.09, green: 0.16, blue: 0.24),
                    Color(red: 0.07, green: 0.11, blue: 0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                hudHeader
                Divider()
                    .background(Color.white.opacity(0.2))

                GeometryReader { geo in
                    ZStack {
                        // Decoración sutil de fondo
                        backgroundGrid(in: geo.size)

                        // Frutas y verduras cayendo
                        ForEach(fallingItems) { item in
                            produceView(item)
                                .position(x: item.x, y: item.y)
                        }

                        // Textos flotantes (+10, ¡Súper Carrito!, -1 Vida)
                        ForEach(floatingTexts) { floating in
                            Text(floating.text)
                                .font(.poppins(15, .bold))
                                .foregroundStyle(floating.color)
                                .shadow(color: .black.opacity(0.6), radius: 2, y: 1)
                                .opacity(floating.opacity)
                                .position(x: floating.x, y: floating.y)
                        }

                        // Carrito de compras en la parte inferior
                        shoppingCartView
                            .frame(width: cartWidth, height: cartHeight)
                            .scaleEffect(cartBounceScale)
                            .position(x: cartX, y: cartY(in: geo.size))

                        // Mensaje central (Inicio / Cambio de Nivel / Game Over)
                        if showBanner {
                            bannerOverlay
                                .transition(.scale(scale: 0.8).combined(with: .opacity))
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard playAreaSize.width > 0 else { return }
                                if !isPlaying && !isGameOver && !isPausedBetweenLevels {
                                    startGame()
                                }
                                let half = cartWidth / 2
                                cartX = min(max(value.location.x, half), playAreaSize.width - half)
                            }
                    )
                    .onTapGesture {
                        handleScreenTap()
                    }
                    .onAppear {
                        playAreaSize = geo.size
                        cartX = geo.size.width / 2
                    }
                    .onChange(of: geo.size) { _, newSize in
                        playAreaSize = newSize
                        let half = cartWidth / 2
                        cartX = min(max(cartX, half), newSize.width - half)
                    }
                }
            }
        }
        .onReceive(gameTimer) { now in
            gameTick(now: now)
        }
    }

    // MARK: - HUD Superior

    private var hudHeader: some View {
        VStack(spacing: 8) {
            HStack(alignment: .center) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .bold))
                        Text("Salir")
                            .font(.poppins(13, .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.14)))
                }
                .buttonStyle(.plain)

                Spacer()

                // Indicador de Nivel
                HStack(spacing: 6) {
                    Image(systemName: "flag.checkered")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.fiGold)
                    Text("Nivel \(currentLevel) · \(levelName)")
                        .font(.poppins(12, .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.fiTeal.opacity(0.35)))
                .overlay(Capsule().stroke(Color.fiTeal, lineWidth: 1))

                Spacer()

                // Vidas (3 frutas/corazones)
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { index in
                        Text(index < lives ? "🍎" : "🖤")
                            .font(.system(size: 17))
                            .scaleEffect(index < lives ? 1.0 : 0.85)
                    }
                }
                .offset(x: livesShakeOffset)
            }

            HStack {
                Text("Puntos: \(score)")
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .scaleEffect(hudScorePulse)

                Spacer()

                // Barra de progreso hacia el siguiente nivel
                levelProgressBar

                Spacer()

                Text("Récord: \(max(score, highScore))")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.fiGold)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.25))
    }

    private var levelProgressBar: some View {
        let previousTarget: Int = {
            switch currentLevel {
            case 1: return 0
            case 2: return 10
            case 3: return 22
            case 4: return 36
            default: return 52 + (currentLevel - 5) * 20
            }
        }()
        let totalNeeded = max(1, levelTargetCount - previousTarget)
        let currentProgress = min(max(0, caughtCount - previousTarget), totalNeeded)
        let ratio = CGFloat(currentProgress) / CGFloat(totalNeeded)

        return VStack(spacing: 2) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                    Capsule()
                        .fill(LinearGradient(colors: [.fiTeal, .fiGold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * ratio)
                }
            }
            .frame(width: 90, height: 6)

            Text("\(currentProgress)/\(totalNeeded)")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    // MARK: - Vistas de Elementos

    private func produceView(_ item: FallingProduce) -> some View {
        ZStack {
            Circle()
                .fill(item.type.glowColor.opacity(0.22))
                .frame(width: itemSize + 8, height: itemSize + 8)

            if item.type.isPowerUp {
                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: itemSize + 4, height: itemSize + 4)
            }

            Text(item.type.emoji)
                .font(.system(size: 30))
                .rotationEffect(.degrees(item.rotation))
        }
    }

    private var shoppingCartView: some View {
        ZStack(alignment: .top) {
            // Cuerpo de la canasta del carrito
            VStack(spacing: 2) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: isCartExpanded
                                    ? [Color.green, Color.fiTeal]
                                    : [Color.fiTeal, Color.fiTealDark],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 36)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isCartExpanded ? Color.yellow : Color.fiGold, lineWidth: 2.5)
                        )
                        .shadow(color: (isCartExpanded ? Color.green : Color.fiTeal).opacity(0.6), radius: 8, y: 2)

                    // Rejilla decorativa de carrito e ícono
                    HStack(spacing: 6) {
                        Image(systemName: "cart.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                        Text(isCartExpanded ? "SÚPER" : "FIAMAS")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }

                // Ruedas del carrito
                HStack {
                    Circle()
                        .fill(Color.fiGold)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    Spacer()
                    Circle()
                        .fill(Color.fiGold)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                }
                .padding(.horizontal, 14)
            }
        }
    }

    private var bannerOverlay: some View {
        VStack(spacing: 14) {
            Text(bannerTitle)
                .font(.poppins(24, .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text(bannerSubtitle)
                .font(.poppins(14, .medium))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            if isGameOver {
                HStack(spacing: 12) {
                    Button {
                        restartGame()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                            Text("Jugar de nuevo")
                        }
                        .font(.poppins(14, .semibold))
                        .foregroundStyle(Color.fiNavy)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.fiGold))
                    }
                    .buttonStyle(.plain)

                    Button {
                        dismiss()
                    } label: {
                        Text("Salir")
                            .font(.poppins(14, .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 6)
            }
        }
        .padding(24)
        .frame(maxWidth: 320)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 0.10, green: 0.15, blue: 0.24).opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.fiTeal.opacity(0.6), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
        )
    }

    private func backgroundGrid(in size: CGSize) -> some View {
        ZStack {
            // Líneas sutiles de carril
            HStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { _ in
                    Spacer()
                    Rectangle()
                        .fill(Color.white.opacity(0.03))
                        .frame(width: 1)
                }
                Spacer()
            }
        }
    }

    private func cartY(in size: CGSize) -> CGFloat {
        size.height - 48
    }

    // MARK: - Lógica del Juego (60 FPS)

    private func handleScreenTap() {
        if isGameOver {
            restartGame()
        } else if isPausedBetweenLevels {
            resumeNextLevel()
        } else if !isPlaying {
            startGame()
        }
    }

    private func startGame() {
        withAnimation(.spring(duration: 0.3)) {
            showBanner = false
        }
        lastUpdateTime = .now
        timeSinceLastSpawn = 0
        isPlaying = true
        isPausedBetweenLevels = false
    }

    private func restartGame() {
        score = 0
        lives = 3
        currentLevel = 1
        caughtCount = 0
        isGameOver = false
        isPausedBetweenLevels = false
        isCartExpanded = false
        cartWidth = baseCartWidth
        powerUpRemainingTime = 0
        fallingItems.removeAll()
        floatingTexts.removeAll()
        cartX = playAreaSize.width / 2
        startGame()
    }

    private func resumeNextLevel() {
        withAnimation(.spring(duration: 0.3)) {
            showBanner = false
        }
        lastUpdateTime = .now
        timeSinceLastSpawn = 0
        isPausedBetweenLevels = false
        isPlaying = true
    }

    private func gameTick(now: Date) {
        let dt = min(now.timeIntervalSince(lastUpdateTime), 0.05)
        lastUpdateTime = now

        guard isPlaying, !isGameOver, !isPausedBetweenLevels, playAreaSize.width > 0 else { return }

        // Controlar tiempo de Power-Up del Súper Carrito
        if isCartExpanded {
            powerUpRemainingTime -= dt
            if powerUpRemainingTime <= 0 {
                withAnimation(.spring(duration: 0.35)) {
                    isCartExpanded = false
                    cartWidth = baseCartWidth
                }
            }
        }

        // Generar nuevas frutas o verduras desde arriba
        timeSinceLastSpawn += dt
        if timeSinceLastSpawn >= spawnInterval {
            timeSinceLastSpawn = 0
            spawnProduce()
        }

        // Actualizar textos flotantes
        for i in floatingTexts.indices.reversed() {
            floatingTexts[i].y -= 45 * CGFloat(dt)
            floatingTexts[i].opacity -= 1.1 * dt
            if floatingTexts[i].opacity <= 0 {
                floatingTexts.remove(at: i)
            }
        }

        // Posición actual del carrito
        let currentCartY = cartY(in: playAreaSize)
        let cartRect = CGRect(
            x: cartX - cartWidth / 2,
            y: currentCartY - cartHeight / 2,
            width: cartWidth,
            height: cartHeight
        )

        // Mover frutas y verificar colisión con carrito o caída al suelo
        for i in fallingItems.indices.reversed() {
            fallingItems[i].y += fallingItems[i].speed * CGFloat(dt)
            fallingItems[i].rotation += fallingItems[i].rotationSpeed * dt

            let item = fallingItems[i]
            let itemRect = CGRect(
                x: item.x - itemSize / 2,
                y: item.y - itemSize / 2,
                width: itemSize,
                height: itemSize
            )

            // 1. ¿El carrito atrapó la fruta/verdura?
            if itemRect.intersects(cartRect) {
                catchProduce(item)
                fallingItems.remove(at: i)
                continue
            }

            // 2. ¿Se cayó fuera del borde inferior?
            if item.y - itemSize / 2 > playAreaSize.height {
                fallingItems.remove(at: i)
                if !item.type.isPowerUp {
                    handleMissedProduce(atX: item.x)
                    if isGameOver { break }
                }
            }
        }
    }

    private func spawnProduce() {
        let margin: CGFloat = 34
        guard playAreaSize.width > margin * 2 else { return }
        let randomX = CGFloat.random(in: margin...(playAreaSize.width - margin))

        // 10% de probabilidad de soltar la estrella Súper Carrito
        let isSpecial = Int.random(in: 1...100) <= 10
        let chosenType = isSpecial ? Self.powerUpItem : Self.catalog.randomElement()!

        let newItem = FallingProduce(
            type: chosenType,
            x: randomX,
            y: -itemSize,
            speed: CGFloat.random(in: fallSpeedRange),
            rotation: Double.random(in: -15...15),
            rotationSpeed: Double.random(in: -90...90)
        )
        fallingItems.append(newItem)
    }

    private func catchProduce(_ item: FallingProduce) {
        score += item.type.points
        caughtCount += 1

        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: highScoreKey)
        }

        // Animación de pulso en carrito y puntaje
        withAnimation(.spring(response: 0.2, dampingFraction: 0.45)) {
            cartBounceScale = 1.15
            hudScorePulse = 1.18
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                cartBounceScale = 1.0
                hudScorePulse = 1.0
            }
        }

        if item.type.isPowerUp {
            expandCartFor10Seconds()
            addFloatingText("¡Súper Carrito! +\(item.type.points)", color: .cyan, x: item.x, y: item.y)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } else {
            addFloatingText("+\(item.type.points)", color: .fiGold, x: item.x, y: item.y)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }

        // Comprobar si sube de nivel
        if caughtCount >= levelTargetCount {
            advanceToNextLevel()
        }
    }

    private func expandCartFor10Seconds() {
        powerUpRemainingTime = 10.0
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            isCartExpanded = true
            cartWidth = expandedCartWidth
            let half = cartWidth / 2
            cartX = min(max(cartX, half), playAreaSize.width - half)
        }
    }

    private func handleMissedProduce(atX x: CGFloat) {
        lives -= 1
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        addFloatingText("¡Se cayó! -1 🍎", color: .fiDanger, x: min(max(x, 60), playAreaSize.width - 60), y: playAreaSize.height - 70)

        // Efecto shake en las vidas
        withAnimation(.linear(duration: 0.06)) { livesShakeOffset = -10 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            withAnimation(.linear(duration: 0.06)) { livesShakeOffset = 10 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.linear(duration: 0.06)) { livesShakeOffset = -6 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.linear(duration: 0.06)) { livesShakeOffset = 0 }
        }

        if lives <= 0 {
            triggerGameOver()
        }
    }

    private func advanceToNextLevel() {
        isPlaying = false
        isPausedBetweenLevels = true
        fallingItems.removeAll()
        currentLevel += 1

        UINotificationFeedbackGenerator().notificationOccurred(.success)

        bannerTitle = "¡Nivel \(currentLevel)! 🚀"
        bannerSubtitle = "\(levelName)\nVelocidad aumentada\n\nToca para continuar"
        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
            showBanner = true
        }
    }

    private func triggerGameOver() {
        isPlaying = false
        isGameOver = true
        fallingItems.removeAll()

        let savedHigh = UserDefaults.standard.integer(forKey: highScoreKey)
        let best = max(score, savedHigh)
        if score > savedHigh {
            UserDefaults.standard.set(score, forKey: highScoreKey)
            highScore = score
        }

        UINotificationFeedbackGenerator().notificationOccurred(.error)

        bannerTitle = "¡Fin del Juego! 🛒"
        bannerSubtitle = "Dejaste caer 3 frutas o verduras.\nNivel alcanzado: \(currentLevel)\nPuntos: \(score)  |  Récord: \(best)"
        withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
            showBanner = true
        }
    }

    private func addFloatingText(_ text: String, color: Color, x: CGFloat, y: CGFloat) {
        let item = FloatingTextItem(text: text, color: color, x: x, y: y)
        floatingTexts.append(item)
    }
}

#Preview {
    FiamasMarketGameView()
}
