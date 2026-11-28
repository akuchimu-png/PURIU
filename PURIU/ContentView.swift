import SwiftUI

private enum PuriStyle: String, CaseIterable, Identifiable {
    case babyPink = "BabyPink"
    case milkWhite = "MilkWhite"
    case sodaBlue = "SodaBlue"

    var id: Self { self
    }

    var title: String {
        switch self {
        case .babyPink: "ベビーピンク"
        case .milkWhite: "ミルクホワイト"
        case .sodaBlue: "ソーダブルー"
        }
    }

    var englishName: String {
        switch self {
        case .babyPink: "BABY PINK"
        case .milkWhite: "MILK WHITE"
        case .sodaBlue: "SODA BLUE"
        }
    }

    var cardTitle: String {
        englishName.replacingOccurrences(of: " ", with: "\n")
    }

    var description: String {
        switch self {
        case .babyPink: "じゅわっとピンクの\n甘めな仕上がり"
        case .milkWhite: "やわらかな光で\nふんわり明るい仕上がり"
        case .sodaBlue: "すっきり青みの\n透明感のある仕上がり"
        }
    }

    var tint: Color {
        switch self {
        case .babyPink: Color(red: 1, green: 0.79, blue: 0.87)
        case .milkWhite: Color(red: 1, green: 0.94, blue: 0.81)
        case .sodaBlue: Color(red: 0.80, green: 0.90, blue: 1)
        }
    }

    var symbol: String {
        switch self {
        case .babyPink: "heart.fill"
        case .milkWhite: "star.fill"
        case .sodaBlue: "sparkle"
        }
    }

    func shifted(by amount: Int) -> Self {
        let styles = Self.allCases
        let index = styles.firstIndex(of: self) ?? 0
        return styles[(index + amount + styles.count) % styles.count]
    }
}

private let ink = Color(red: 0.23, green: 0.09, blue: 0.20)
private let raspberry = Color(red: 0.70, green: 0.13, blue: 0.36)
private let paper = Color(red: 1, green: 0.98, blue: 0.94)

struct ContentView: View {
    @State private var style: PuriStyle?
    @State private var carouselPage: Int? = 0
    @State private var photoCount = 4
    @State private var showsCustomCount = false
    @State private var showsCoinScreen = false
    @State private var walletOpen = false
    @State private var coinInserted = false
    @State private var showsMirror = false
    @GestureState private var coinOffset: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var styles: [PuriStyle] { PuriStyle.allCases }

    private func styleIndex(for page: Int) -> Int {
        (page + styles.count) % styles.count
    }

    var body: some View {
        GeometryReader { viewport in
            let wideLayout = viewport.size.width >= 600
            let sideInset: CGFloat = wideLayout ? 24 : 14
            let cardHeight: CGFloat = wideLayout ? max(192, min(viewport.size.width * 0.32, viewport.size.height - 430, 300)) : 192
            let setupStyle = style ?? styles[styleIndex(for: carouselPage ?? 0)]

            ScrollView {
                VStack(spacing: 12) {
                    // Reserve the taller screen's space so the cabinet hardware stays in place.
                    ZStack(alignment: .top) {
                        stylePicker(cardHeight: cardHeight)
                            .opacity(style == nil ? 1 : 0)
                            .allowsHitTesting(style == nil)
                            .accessibilityHidden(style != nil)

                        setup(setupStyle)
                            .opacity(style != nil && !showsCoinScreen ? 1 : 0)
                            .allowsHitTesting(style != nil && !showsCoinScreen)
                            .accessibilityHidden(style == nil || showsCoinScreen)

                        if showsCoinScreen {
                            coinScreen(setupStyle)
                        }
                    }

                    cabinetHardware
                }
                .frame(maxWidth: wideLayout ? .infinity : 480)
                .padding(.horizontal, sideInset)
                .padding(.bottom, showsCoinScreen ? 44 : 28)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
        }
        .foregroundStyle(ink)
        .background {
            cabinetBackground.ignoresSafeArea()
        }
        .preferredColorScheme(.light)
        .sensoryFeedback(.success, trigger: coinInserted) { _, inserted in inserted }
        .fullScreenCover(isPresented: $showsMirror) {
            MirrorView()
        }
    }

    private var cabinetBackground: some View {
        Color.white
            .overlay {
                HStack {
                    cabinetEdge
                    Spacer(minLength: 0)
                    cabinetEdge.scaleEffect(x: -1, y: 1)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var cabinetEdge: some View {
        LinearGradient(
            colors: [Color(white: 0.90), .white],
            startPoint: .leading, endPoint: .trailing
        )
        .frame(width: 12)
        .overlay(alignment: .leading) {
            Rectangle().fill(Color(white: 0.84)).frame(width: 1)
        }
    }

    private func stylePicker(cardHeight: CGFloat) -> some View {
        VStack(spacing: 12) {
            wordmark

            styleMonitor(cardHeight: cardHeight)
        }
    }

    private func styleMonitor(cardHeight: CGFloat) -> some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                stepLabel(1, "SELECT STYLE")
                Text("加工をえらぶ")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .accessibilityAddTraits(.isHeader)
                Text("矢印かスワイプで切り替え、カードをタップ。")
                    .font(.subheadline.weight(.medium))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            styleCarousel(cardHeight: cardHeight)
        }
        .modifier(BoothMonitor())
    }

    private var cabinetHardware: some View {
        VStack(spacing: 12) {
            CoinSlot()
                .frame(maxWidth: .infinity)
                .overlay {
                    if showsCoinScreen {
                        walletTray
                            .frame(height: 124)
                    }
                }
            speakerGrille
                .foregroundStyle(Color(white: 0.65))
        }
        .padding(.top, 72)
    }

    private func coinScreen(_ style: PuriStyle) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                showsCoinScreen = false
            } label: {
                Label("枚数選択へ", systemImage: "chevron.left")
                    .font(.system(size: 12, weight: .heavy))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(paper, in: Capsule())
                    .overlay { Capsule().strokeBorder(ink, lineWidth: 1.5) }
            }
            .buttonStyle(.plain)

            VStack(spacing: 12) {
                stepLabel(3, "INSERT COIN")
                Image(systemName: coinInserted ? "checkmark.circle" : "circle.circle")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(raspberry)
                    .accessibilityHidden(true)
                Text(coinInserted ? "鏡でビジュを確認しよう！" : "コインを入れてね")
                    .font(.system(size: 29, weight: .black, design: .rounded))
                    .accessibilityAddTraits(.isHeader)
                Text("\(style.title)  ／  \(photoCount)枚")
                    .font(.subheadline.weight(.bold))
                if coinInserted {
                    Button {
                        showsMirror = true
                    } label: {
                        Label("鏡を見る", systemImage: "sparkles")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(paper)
                            .padding(.horizontal, 24)
                            .frame(minHeight: 46)
                            .background(ink, in: .rect(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(walletOpen ? "財布からコインを引き出して、丸い投入口へ。" : "財布をタップして開いてね。")
                        .font(.subheadline)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 245)
            .modifier(BoothMonitor())
        }
    }

    private var walletTray: some View {
        GeometryReader { tray in
            let slot = CGPoint(x: tray.size.width / 2, y: tray.size.height / 2)
            let walletWidth = min(156, max(100, slot.x - 53))
            let walletX = tray.size.width - walletWidth / 2 - 5
            let walletY = slot.y + 12
            Button {
                animate { walletOpen.toggle() }
            } label: {
                WalletView(open: walletOpen)
                    .frame(width: walletWidth, height: 99)
                    .contentShape(Rectangle())
            }
                .buttonStyle(.plain)
                .accessibilityLabel(walletOpen ? "財布を閉じる" : "財布を開く")
                .position(x: walletX, y: walletY)

            if walletOpen && !coinInserted {
                BoothCoin()
                    .position(x: walletX + coinOffset.width, y: walletY - 22 + coinOffset.height)
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 3, coordinateSpace: .named("walletTray"))
                            .updating($coinOffset) { value, offset, _ in
                                offset = value.translation
                            }
                            .onEnded { value in
                                if hypot(value.location.x - slot.x, value.location.y - slot.y) <= 38 {
                                    insertCoin()
                                }
                            }
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("財布のコイン")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { insertCoin() }
            }
        }
        .coordinateSpace(name: "walletTray")
    }

    private func beginCoinScreen() {
        walletOpen = false
        coinInserted = false
        showsCoinScreen = true
    }

    private func insertCoin() {
        coinInserted = true
    }

    private func styleCarousel(cardHeight: CGFloat) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 6) {
                carouselArrow("chevron.left", label: "前の加工", amount: -1)

                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) {
                        // The extra pages let an end card slide directly to the opposite end.
                        ForEach(-1...styles.count, id: \.self) { page in
                            styleCard(styles[styleIndex(for: page)])
                                .frame(height: cardHeight)
                                .containerRelativeFrame(.horizontal)
                                .id(page)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $carouselPage)
                .onScrollPhaseChange { _, phase in
                    guard phase == .idle, let page = carouselPage else { return }
                    let index = styleIndex(for: page)
                    if page != index {
                        var transaction = Transaction(animation: nil)
                        transaction.disablesAnimations = true
                        withTransaction(transaction) { carouselPage = index }
                    }
                }
                .scrollIndicators(.hidden)
                .frame(height: cardHeight)

                carouselArrow("chevron.right", label: "次の加工", amount: 1)
            }

            HStack(spacing: 0) {
                ForEach(styles.indices, id: \.self) { index in
                    let isVisible = styleIndex(for: carouselPage ?? 0) == index
                    Button {
                        animate { carouselPage = index }
                    } label: {
                        Capsule()
                            .fill(isVisible ? ink : paper)
                            .overlay { Capsule().strokeBorder(ink, lineWidth: 1) }
                            .frame(width: isVisible ? 16 : 7, height: 7)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(styles[index].title)を表示")
                    .accessibilityAddTraits(isVisible ? .isSelected : [])
                }
            }
        }
    }

    private func carouselArrow(_ symbol: String, label: String, amount: Int) -> some View {
        Button {
            let page = carouselPage ?? 0
            guard styles.indices.contains(page) else { return }
            let next = page + amount
            animate { carouselPage = reduceMotion ? styleIndex(for: next) : next }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 42)
                .background(ink)
                .frame(width: 44, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var wordmark: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "sparkle")
                    .font(.system(size: 25, weight: .medium))
                    .rotationEffect(.degrees(-12))
                    .foregroundStyle(raspberry)
                    .accessibilityHidden(true)

                Text("PURIU")
                    .font(.system(size: 56, weight: .black, design: .rounded))
                    .italic()
                    .tracking(-3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .shadow(color: .white, radius: 0, x: 0, y: 3)
                    .accessibilityAddTraits(.isHeader)

                Image(systemName: "sparkles")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(raspberry)
                    .accessibilityHidden(true)
            }

            Text("ポケットのプリクラ")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(3)
                .foregroundStyle(raspberry)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 3)
    }

    private func styleCard(_ style: PuriStyle) -> some View {
        Button {
            carouselPage = styles.firstIndex(of: style)
            self.style = style
        } label: {
            HStack(spacing: 0) {
                portrait(style)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(ink).frame(width: 1)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: style.symbol)
                        .font(.system(size: 21, weight: .black))
                        .foregroundStyle(raspberry)
                        .rotationEffect(.degrees(-14))

                    Text(style.cardTitle)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .tracking(-1.8)
                        .lineSpacing(-8)
                        .minimumScaleFactor(0.65)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityHidden(true)

                    Text(style.title)
                        .font(.system(size: 13, weight: .heavy))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)

                    Text(style.description)
                        .font(.system(size: 11, weight: .medium))
                        .lineSpacing(1)
                        .lineLimit(3)
                        .minimumScaleFactor(0.85)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack {
                        Spacer(minLength: 0)
                        arrowMark
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .background(style.tint)
            .overlay {
                Rectangle().strokeBorder(ink, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(style.title)
        .accessibilityHint("この加工で撮影枚数を選ぶ")
    }

    private func portrait(_ style: PuriStyle) -> some View {
        GeometryReader { geometry in
            Image(style.rawValue)
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
                .clipped()
        }
        .accessibilityHidden(true)
    }

    private var arrowMark: some View {
        Image(systemName: "arrow.up.right")
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(paper)
            .frame(width: 24, height: 24)
            .background(ink, in: Circle())
            .accessibilityHidden(true)
    }

    private func setup(_ style: PuriStyle) -> some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    self.style = nil
                } label: {
                    Label("加工選択へ", systemImage: "chevron.left")
                        .font(.system(size: 12, weight: .heavy))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(paper, in: Capsule())
                        .overlay { Capsule().strokeBorder(ink, lineWidth: 1.5) }
                }
                .buttonStyle(.plain)
                Spacer()
                Text("PURIU")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .italic()
                    .tracking(-1)
            }

            monitor(style)
        }
    }

    private func monitor(_ style: PuriStyle) -> some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                stepLabel(2, "PHOTO SETUP")
                Text("枚数をえらぶ")
                    .font(.system(size: 29, weight: .black, design: .rounded))
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 8) {
                HStack(spacing: 5) {
                    styleArrow("chevron.left", label: "前の加工", amount: -1)

                    VStack(spacing: 3) {
                        Text(style.englishName)
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .tracking(-0.8)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(style.title)
                            .font(.system(size: 12, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("加工、\(style.title)")

                    styleArrow("chevron.right", label: "次の加工", amount: 1)
                }

                portrait(style)
                    .frame(width: 90, height: 88)
                    .padding(4)
                    .background(.white)
                    .overlay { Rectangle().strokeBorder(ink, lineWidth: 1) }
            }
            .padding(8)
            .background(style.tint)
            .overlay { Rectangle().strokeBorder(ink, lineWidth: 1) }

            Text("撮影する枚数")
                .font(.system(size: 12, weight: .heavy))

            HStack(spacing: 8) {
                ForEach([4, 6, 12], id: \.self) { count in
                    countButton(count)
                }
            }

            customCountControls
        }
        .modifier(BoothMonitor())
    }

    private func styleArrow(_ icon: String, label: String, amount: Int) -> some View {
        Button {
            animate {
                let nextStyle = style?.shifted(by: amount)
                style = nextStyle
                carouselPage = nextStyle.flatMap { styles.firstIndex(of: $0) }
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .black))
                .frame(width: 35, height: 35)
                .background(paper, in: Circle())
                .overlay { Circle().strokeBorder(ink, lineWidth: 1.5) }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func countButton(_ count: Int) -> some View {
        let selected = !showsCustomCount && photoCount == count
        return Button {
            photoCount = count
            showsCustomCount = false
            beginCoinScreen()
        } label: {
            Text("\(count)枚")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(selected ? paper : ink)
                .background(selected ? ink : paper, in: .rect(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(ink, lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var customCountControls: some View {
        ZStack {
            Button {
                animate { showsCustomCount = true }
            } label: {
                Label("自由に選ぶ（4〜20枚）", systemImage: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .heavy))
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .foregroundStyle(showsCustomCount ? paper : ink)
                    .background(showsCustomCount ? ink : paper, in: .rect(cornerRadius: 10))
                    .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(ink, lineWidth: 1.5) }
            }
            .buttonStyle(.plain)
            .opacity(showsCustomCount ? 0 : 1)
            .allowsHitTesting(!showsCustomCount)
            .accessibilityHidden(showsCustomCount)

            HStack(spacing: 8) {
                Stepper(value: $photoCount, in: 4...20) {
                    Text("\(photoCount)枚")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityLabel("撮影する枚数、\(photoCount)枚")
                }

                Button("決定", action: beginCoinScreen)
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(paper)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 44)
                    .background(ink, in: .rect(cornerRadius: 7))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 5)
            .frame(minHeight: 46)
            .background(paper, in: .rect(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(ink, lineWidth: 1.5) }
            .opacity(showsCustomCount ? 1 : 0)
            .allowsHitTesting(showsCustomCount)
            .accessibilityHidden(!showsCustomCount)
        }
    }

    private func stepLabel(_ number: Int, _ title: String) -> some View {
        Text("STEP 0\(number)  /  \(title)")
            .font(.system(size: 10, weight: .heavy, design: .monospaced))
            .tracking(1.2)
            .foregroundStyle(raspberry)
            .accessibilityHidden(true)
    }

    private var speakerGrille: some View {
        HStack(spacing: 4) {
            ForEach(0..<9) { _ in
                Capsule().frame(width: 4, height: 10)
            }
        }
        .accessibilityHidden(true)
    }

    private func animate(_ changes: () -> Void) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.23), changes)
    }
}

private struct BoothMonitor: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(Color(red: 0.98, green: 0.96, blue: 0.98))
            .overlay { Rectangle().strokeBorder(Color(white: 0.17), lineWidth: 2) }
            .compositingGroup()
            .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 2)
    }
}

private struct WalletView: View {
    let open: Bool
    private let cloth = Color(red: 0.19, green: 0.34, blue: 0.22)

    var body: some View {
        ZStack(alignment: .top) {
            Ellipse()
                .fill(.linearGradient(colors: [cloth, Color(red: 0.09, green: 0.22, blue: 0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    Canvas { context, size in
                        for y in stride(from: CGFloat(11), to: size.height, by: 21) {
                            for x in stride(from: CGFloat(4), to: size.width, by: 24) {
                                let center = CGPoint(x: x + (Int(y / 21) % 2 == 0 ? 0 : 12), y: y)
                                var curl = Path()
                                for step in 0...30 {
                                    let angle = Double(step) * 0.18
                                    let radius = 7 - Double(step) * 0.17
                                    let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                                    if step == 0 { curl.move(to: point) } else { curl.addLine(to: point) }
                                }
                                context.stroke(curl, with: .color(Color(red: 0.86, green: 0.86, blue: 0.64).opacity(0.64)), lineWidth: 1.5)
                            }
                        }
                    }
                    .clipShape(Ellipse())
                }
                .overlay { Ellipse().strokeBorder(.black.opacity(0.36), lineWidth: 1) }
                .padding(.top, 21)

            if open {
                Ellipse()
                    .fill(Color(red: 0.07, green: 0.16, blue: 0.10))
                    .overlay { Ellipse().strokeBorder(cloth, lineWidth: 4) }
                    .frame(width: 70, height: 29)
                    .offset(y: 15)
            }

            HStack(spacing: open ? 48 : -9) {
                ForEach([false, true], id: \.self) { right in
                    Ellipse()
                        .fill(.linearGradient(colors: [cloth.opacity(0.83), cloth], startPoint: .top, endPoint: .bottom))
                        .overlay { Ellipse().strokeBorder(.black.opacity(0.23), lineWidth: 1) }
                        .frame(width: 31, height: 14)
                        .rotationEffect(.degrees(right ? 25 : -25))
                }
            }
            .offset(y: 15)

            if !open {
                Ellipse().fill(cloth).frame(width: 19, height: 16).offset(y: 13)
            }
        }
        .shadow(color: .black.opacity(0.22), radius: 3, x: 0, y: 3)
    }
}

private struct BoothCoin: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(.linearGradient(
                    colors: [Color(red: 1, green: 0.95, blue: 0.63), Color(red: 0.85, green: 0.61, blue: 0.22), Color(red: 0.96, green: 0.80, blue: 0.39)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .strokeBorder(Color(red: 0.47, green: 0.31, blue: 0.09), lineWidth: 1)

            Circle()
                .strokeBorder(Color(white: 0.97).opacity(0.8), lineWidth: 1)
                .padding(3)

            Text("P")
                .font(.system(size: 12, weight: .heavy, design: .serif))
                .foregroundStyle(Color(white: 0.28))
                .shadow(color: .white.opacity(0.7), radius: 0, x: 0, y: 1)
        }
        .frame(width: 36, height: 36)
        .frame(width: 46, height: 46)
        .contentShape(Rectangle())
        .shadow(color: .black.opacity(0.23), radius: 2, x: 0, y: 2)
    }
}

private struct CoinSlot: View {
    var body: some View {
        Circle()
            .fill(LinearGradient(
                colors: [.white, Color(white: 0.79), Color(white: 0.52)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ))
            .overlay {
                Circle().strokeBorder(Color(white: 0.52), lineWidth: 1)
            }
            .overlay {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(white: 0.60), Color(white: 0.91)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .overlay {
                        Circle().strokeBorder(.white.opacity(0.85), lineWidth: 1)
                    }
                    .padding(8)
            }
            .overlay {
                Capsule()
                    .fill(Color(white: 0.13))
                    .frame(width: 10, height: 36)
                    .padding(3)
                    .background(Color(white: 0.44), in: Capsule())
                    .overlay { Capsule().strokeBorder(.white.opacity(0.75), lineWidth: 1) }
            }
            .frame(width: 76, height: 76)
            .shadow(color: .black.opacity(0.19), radius: 3, x: 0, y: 3)
            .accessibilityLabel("コイン投入口")
    }
}

#Preview {
    ContentView()
}
