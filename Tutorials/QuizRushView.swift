import SwiftUI

struct QuizRushView: View {
    // The view owns its ViewModel and keeps it alive for as long as the view exists
    @StateObject private var viewModel = QuizViewModel()

    // The player's choices, remembered between launches
    @AppStorage("quizCategoryID") private var categoryID = 0
    @AppStorage("quizDifficulty") private var difficultyRaw = QuizDifficulty.any.rawValue

    private let letters = ["A", "B", "C", "D"]

    private var selectedCategory: QuizCategory {
        QuizCategory.all.first { $0.id == categoryID } ?? .any
    }

    private var selectedDifficulty: QuizDifficulty {
        QuizDifficulty(rawValue: difficultyRaw) ?? .any
    }

    private var isSetup: Bool {
        if case .setup = viewModel.state { return true }
        return false
    }

    var body: some View {
        VStack(spacing: 14) {
            titleBlock

            // One case per state: enum + switch is how async UI is handled properly
            switch viewModel.state {
            case .setup:
                setupView
            case .loading:
                loadingView
            case .failed(let message):
                failedView(message: message)
            case .loaded:
                loadedView
            case .finished:
                finishedView
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Stops the timer and any fetch in progress when the player leaves
        .onDisappear {
            viewModel.stopActivity()
        }
        .neonScreen(accent: Theme.neonOrange)
    }

    // MARK: - Title (big and stacked on the setup screen, one line elsewhere)
    @ViewBuilder
    private var titleBlock: some View {
        if isSetup {
            VStack(spacing: -8) {
                NeonTitle(text: "QUIZ", colors: [Theme.gold, Theme.neonOrange], size: 56)
                NeonTitle(text: "RUSH", colors: [Theme.gold, Theme.neonOrange], size: 56)
            }
        } else {
            NeonTitle(text: "QUIZ RUSH", colors: [Theme.gold, Theme.neonOrange], size: 36)
                .frame(height: 52)
                .padding(.horizontal, 50)
        }
    }

    // MARK: - Setup state (category + difficulty)
    private var setupView: some View {
        VStack(spacing: 16) {
            orb

            // "CHOOSE YOUR ROUND" with side dashes
            HStack(spacing: 10) {
                Capsule().fill(Theme.neonOrange.opacity(0.6)).frame(width: 28, height: 3)
                Text("CHOOSE YOUR ROUND")
                    .font(.system(size: 20, weight: .heavy))
                    .tracking(1)
                    .foregroundColor(.white)
                Capsule().fill(Theme.neonOrange.opacity(0.6)).frame(width: 28, height: 3)
            }

            // Category dropdown
            VStack(alignment: .leading, spacing: 8) {
                Text("CATEGORY")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(1)
                    .foregroundColor(.white.opacity(0.6))

                Menu {
                    ForEach(QuizCategory.all) { category in
                        Button {
                            categoryID = category.id
                        } label: {
                            Label(category.name, systemImage: icon(for: category.id))
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: icon(for: selectedCategory.id))
                            .font(.system(size: 18))
                            .foregroundColor(Theme.neonOrange)
                            .frame(width: 26)

                        Text(selectedCategory.name)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Spacer()

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .neonPanel(Theme.neonOrange, cut: 10, fill: 0.08)
                }
            }

            // Difficulty selector
            VStack(alignment: .leading, spacing: 8) {
                Text("DIFFICULTY")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(1)
                    .foregroundColor(.white.opacity(0.6))

                HStack(spacing: 0) {
                    ForEach(QuizDifficulty.allCases) { level in
                        let selected = difficultyRaw == level.rawValue

                        Button {
                            difficultyRaw = level.rawValue
                        } label: {
                            Text(level.title.uppercased())
                                .font(.system(size: 14, weight: .bold))
                                .tracking(1)
                                .foregroundColor(selected ? .white : .white.opacity(0.6))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background {
                                    if selected {
                                        Capsule()
                                            .fill(LinearGradient(colors: [Theme.neonOrange.opacity(0.6),
                                                                          Theme.neonOrange.opacity(0.25)],
                                                                 startPoint: .top, endPoint: .bottom))
                                            .overlay(Capsule().stroke(Theme.neonOrange, lineWidth: 1.5))
                                            .shadow(color: Theme.neonOrange.opacity(0.7), radius: 6)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(Capsule().fill(Theme.panel))
                .overlay(Capsule().stroke(Theme.neonOrange.opacity(0.4), lineWidth: 1))
                .animation(.easeInOut(duration: 0.2), value: difficultyRaw)
            }

            Button {
                viewModel.start(category: selectedCategory, difficulty: selectedDifficulty)
            } label: {
                NeonButtonLabel(title: "Start Round", color: Theme.neonOrange)
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 4)

            HStack(spacing: 8) {
                Image(systemName: "list.bullet")
                Text("10 QUESTIONS")
                Text("•")
                Image(systemName: "timer")
                Text("10 SECONDS EACH")
            }
            .font(.system(size: 12, weight: .semibold))
            .tracking(0.8)
            .foregroundColor(.white.opacity(0.6))

            Spacer(minLength: 0)
        }
    }

    // Glowing question-mark orb
    private var orb: some View {
        ZStack {
            Circle()
                .stroke(Theme.neonOrange.opacity(0.25), lineWidth: 2)
                .frame(width: 150, height: 150)

            Circle()
                .stroke(Theme.neonOrange.opacity(0.5),
                        style: StrokeStyle(lineWidth: 8, dash: [24, 14]))
                .frame(width: 128, height: 128)

            Circle()
                .fill(RadialGradient(colors: [Theme.neonOrange.opacity(0.85), Theme.neonOrange.opacity(0.15)],
                                     center: .center, startRadius: 2, endRadius: 52))
                .frame(width: 100, height: 100)
                .shadow(color: Theme.neonOrange.opacity(0.8), radius: 20)

            Image(systemName: "questionmark")
                .font(.system(size: 56, weight: .heavy))
                .foregroundColor(.white)
                .shadow(color: Theme.neonOrange, radius: 10)

            Ellipse()
                .stroke(Theme.neonOrange.opacity(0.6), lineWidth: 1.5)
                .frame(width: 210, height: 56)
                .rotationEffect(.degrees(-8))
        }
        .frame(height: 160)
    }

    // An icon for each Open Trivia DB category
    private func icon(for categoryID: Int) -> String {
        switch categoryID {
        case 9:  return "brain.head.profile"
        case 10: return "book.fill"
        case 11: return "film.fill"
        case 12: return "music.note"
        case 13: return "theatermasks.fill"
        case 14: return "tv.fill"
        case 15: return "gamecontroller.fill"
        case 16: return "dice.fill"
        case 17: return "leaf.fill"
        case 18: return "desktopcomputer"
        case 19: return "function"
        case 20: return "bolt.fill"
        case 21: return "sportscourt.fill"
        case 22: return "globe.europe.africa.fill"
        case 23: return "clock.arrow.circlepath"
        case 24: return "building.columns.fill"
        case 25: return "paintbrush.fill"
        case 26: return "star.fill"
        case 27: return "pawprint.fill"
        case 28: return "car.fill"
        case 29: return "bubble.left.fill"
        case 30: return "gearshape.2.fill"
        case 31: return "sparkles"
        case 32: return "face.smiling.fill"
        default: return "square.grid.2x2.fill"
        }
    }

    // MARK: - Loading state
    private var loadingView: some View {
        VStack(spacing: 18) {
            ProgressView()
                .controlSize(.large)
                .scaleEffect(1.4)
                .tint(Theme.neonOrange)

            Text("LOADING QUESTIONS…")
                .font(.system(size: 15, weight: .semibold))
                .tracking(2)
                .foregroundColor(Theme.neonOrange)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Failed state
    private func failedView(message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()

            ZStack {
                HexagonShape().fill(Theme.panel)
                HexagonShape().stroke(Theme.neonOrange, lineWidth: 2)
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundColor(Theme.neonOrange)
            }
            .frame(width: 96, height: 108)
            .shadow(color: Theme.neonOrange.opacity(0.7), radius: 14)

            Text("COULDN'T LOAD QUESTIONS")
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(.white)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Button {
                viewModel.reload()
            } label: {
                NeonButtonLabel(title: "Retry", color: Theme.neonOrange, showsChevrons: false)
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 6)

            // Only shown when a previous fetch was saved
            if viewModel.hasCachedQuestions {
                Button {
                    viewModel.playWithCachedQuestions()
                } label: {
                    Text("PLAY WITH SAVED QUESTIONS")
                        .font(.system(size: 15, weight: .bold))
                        .tracking(1)
                        .foregroundColor(Theme.neonOrange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .overlay(ChamferedRectangle(cut: 12)
                            .stroke(Theme.neonOrange, lineWidth: 2))
                }
                .buttonStyle(PressableStyle())
            }

            Button("Change category or difficulty") {
                viewModel.showSettings()
            }
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.6))

            Spacer()
        }
    }

    // MARK: - Loaded state
    private var loadedView: some View {
        VStack(spacing: 12) {
            // Shown only while playing with saved questions
            if viewModel.isUsingCache {
                NeonTag(text: "Playing saved questions", color: Theme.neonOrange, icon: "externaldrive.fill")
            }

            // Question number / score / streak
            HStack(spacing: 0) {
                statCell(title: "QUESTION",
                         value: "\(viewModel.currentIndex + 1)/\(viewModel.questions.count)",
                         color: .white)
                statDivider
                statCell(title: "SCORE", value: "\(viewModel.score)", color: Theme.gold)
                statDivider
                statCell(title: "STREAK", value: "\(viewModel.streak)", color: Theme.neonOrange)
            }
            .padding(.vertical, 10)
            .neonPanel(Theme.neonOrange, cut: 12, fill: 0.10)

            neonBar(fraction: Double(viewModel.currentIndex + 1) / Double(max(viewModel.questions.count, 1)),
                    color: Theme.neonOrange)

            // Per-question countdown
            VStack(spacing: 4) {
                HStack {
                    Text("TIME LEFT")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.2)
                        .foregroundColor(.white.opacity(0.6))
                    Spacer()
                    Text("\(Int(ceil(viewModel.timeRemaining)))s")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(timerColor)
                }
                neonBar(fraction: viewModel.timeRemaining / viewModel.questionTime,
                        color: timerColor, height: 8)
            }

            if let question = viewModel.currentQuestion {
                HStack(spacing: 8) {
                    NeonTag(text: question.category, color: Theme.neonOrange)
                    NeonTag(text: question.difficulty, color: Theme.neonCyan)
                }
                .lineLimit(1)

                Text(question.question)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 16)
                    .neonPanel(Theme.neonOrange, cut: 14, fill: 0.08)

                // Speed bonus / time-up message (fixed height so nothing jumps)
                Text(feedbackText)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(viewModel.didTimeOut ? Theme.neonRed : Theme.neonGreen)
                    .frame(height: 18)

                // 4 shuffled answer buttons
                VStack(spacing: 10) {
                    ForEach(Array(viewModel.answers.enumerated()), id: \.element) { index, answer in
                        answerButton(answer, index: index, for: question)
                    }
                }
            }

            Spacer(minLength: 0)
        }
    }

    // Timer bar turns green, then amber, then red
    private var timerColor: Color {
        if viewModel.timeRemaining > 6 {
            return Theme.neonGreen
        } else if viewModel.timeRemaining > 3 {
            return Color(red: 1.0, green: 0.75, blue: 0.0)   // amber
        } else {
            return Theme.neonRed
        }
    }

    private var feedbackText: String {
        if viewModel.didTimeOut {
            return "TIME'S UP!"
        }
        if viewModel.selectedAnswer != nil && viewModel.lastSpeedBonus > 0 {
            return "SPEED BONUS +\(viewModel.lastSpeedBonus)"
        }
        return ""
    }

    // Thin glowing progress bar
    private func neonBar(fraction: Double, color: Color, height: CGFloat = 6) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))

                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, fraction))))
                    .shadow(color: color.opacity(0.7), radius: 5)
            }
        }
        .frame(height: height)
    }

    // One answer button with a letter badge, green / red feedback and a shake on a wrong pick
    private func answerButton(_ answer: String, index: Int, for question: Question) -> some View {
        let isWrongPick = viewModel.selectedAnswer == answer && answer != question.correctAnswer
        let color = answerColor(answer, for: question)
        let revealed = viewModel.selectedAnswer != nil && (color == Theme.neonGreen || color == Theme.neonRed)
        let letter = index < letters.count ? letters[index] : ""

        return Button {
            viewModel.answer(answer)
        } label: {
            HStack(spacing: 12) {
                Text(letter)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(color)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(color.opacity(0.2)))
                    .overlay(Circle().stroke(color, lineWidth: 1.5))

                Text(answer)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .neonPanel(color, cut: 10, fill: revealed ? 0.5 : 0.10)
        }
        .buttonStyle(PressableStyle())
        .modifier(ShakeEffect(active: isWrongPick,
                              animatableData: CGFloat(viewModel.shakeTrigger)))
        .animation(.linear(duration: 0.4), value: viewModel.shakeTrigger)
        .animation(.easeInOut(duration: 0.2), value: viewModel.selectedAnswer)
    }

    // After answering, the correct answer always turns green; a wrong pick turns red
    private func answerColor(_ answer: String, for question: Question) -> Color {
        guard let selected = viewModel.selectedAnswer else { return Theme.neonOrange }
        if answer == question.correctAnswer { return Theme.neonGreen }
        if answer == selected { return Theme.neonRed }
        return Color.white.opacity(0.3)
    }

    private func statCell(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .tracking(1)
                .foregroundColor(.white.opacity(0.6))
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.15))
            .frame(width: 1, height: 36)
    }

    // MARK: - Finished state
    private var finishedView: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 12) {
                Text("ROUND COMPLETE!")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(Theme.neonOrange)
                    .shadow(color: Theme.neonOrange.opacity(0.8), radius: 10)

                Text("\(viewModel.score)")
                    .font(.system(size: 76, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: Theme.neonOrange.opacity(0.6), radius: 10)

                Text("FINAL SCORE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.6))

                HStack(spacing: 10) {
                    NeonTag(text: "\(viewModel.correctCount) of \(viewModel.questions.count) correct",
                            color: Theme.neonGreen, icon: "checkmark.circle.fill")
                    NeonTag(text: "Best streak: \(viewModel.bestStreak)",
                            color: Theme.gold, icon: "flame.fill")
                }
            }
            .padding(.vertical, 26)
            .frame(maxWidth: .infinity)
            .neonPanel(Theme.neonOrange)

            Button {
                viewModel.reload()
            } label: {
                NeonButtonLabel(title: "Play Again", color: Theme.neonOrange)
            }
            .buttonStyle(PressableStyle())

            Button("Change category or difficulty") {
                viewModel.showSettings()
            }
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.6))

            Spacer()
        }
    }
}

// Shakes a view left and right twice when `animatableData` goes up by 1.
// Only the view with `active == true` moves.
struct ShakeEffect: GeometryEffect {
    var active: Bool
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        guard active else { return ProjectionTransform(.identity) }
        let offset = 8 * sin(animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

#Preview {
    NavigationStack {
        QuizRushView()
    }
}
