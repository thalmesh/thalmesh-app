import SwiftUI
import ThalmeshAppCore

/// The card for an agent's question: one item at a time with its options and a "Write my own answer" row, then
/// a review of every item before the answer goes out. It sits above the composer and never replaces it.
struct QuestionCardView: View {
    let question: Question
    let model: AppModel
    /// Kept by the bottom bar, so it survives this card being replaced for a while (a permission request).
    @Binding var walk: QuestionWalk
    let maxHeight: CGFloat
    /// The host refused or did not answer: the sentence for the user. The bottom bar shows it.
    let onNotice: (String) -> Void

    /// The item whose own-answer field is open.
    @State private var writing: Int?
    @State private var draft = ""
    @State private var sending = false
    @FocusState private var draftFocused: Bool

    var body: some View {
        CardFrame(
            title: walk.isReviewing ? "Your answers" : walk.current?.text ?? "",
            subtitle: question.asker + " asks · " + (walk.isReviewing ? "Review" : walk.position),
            accessibilityName: "Question from " + question.asker,
            maxHeight: maxHeight
        ) {
            if let item = walk.current {
                itemBody(item)
            } else {
                reviewBody
            }
        } actions: {
            actions
        }
        .onAppear(perform: showOwnAnswer)
        .onChange(of: walk.step, showOwnAnswer)
        .onChange(of: question, showOwnAnswer)
    }

    /// Opens the own-answer field of the current item when it has one, else closes it.
    private func showOwnAnswer() {
        let own = walk.current.flatMap { walk.ownText[$0.n] }
        writing = own == nil ? nil : walk.current?.n
        draft = own ?? ""
    }

    private func itemBody(_ item: QuestionItem) -> some View {
        VStack(spacing: 8) {
            ForEach(item.options) { option in
                QuestionOptionRow(
                    label: option.label,
                    detail: option.detail,
                    selected: walk.isPicked(option.n),
                    multiple: item.multiSelect
                ) {
                    walk.pick(option.n)
                    writing = nil
                    draft = ""
                }
            }
            QuestionOptionRow(label: "Write my own answer…", selected: writing == item.n, multiple: false) {
                walk.clearPicks()
                writing = item.n
                draftFocused = true
            }
            if writing == item.n {
                TextField("Your answer", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($draftFocused)
                    .padding(12)
                    .frame(minHeight: Theme.target)
                    .background(Theme.panelQuiet, in: RoundedRectangle(cornerRadius: 12))
                    .onChange(of: draft) { walk.write(draft) }
            }
        }
    }

    private var reviewBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(question.items) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.text)
                        .font(.subheadline.weight(.semibold))
                    Text(AnswerSummary.text(for: item, in: walk))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var actions: some View {
        if walk.isReviewing {
            HStack(spacing: 8) {
                Button("Back") { walk.back() }
                    .buttonStyle(CardButtonStyle(kind: .secondary))
                Button("Send", action: send)
                    .buttonStyle(CardButtonStyle(kind: .primary))
                    .disabled(walk.answer == nil || sending)
                    .accessibilityIdentifier("answer-send")
            }
        } else {
            HStack(spacing: 8) {
                Button("Skip") { walk.skip() }
                    .buttonStyle(CardButtonStyle(kind: .secondary))
                Button(isLastItem ? "Review" : "Next") { walk.next() }
                    .buttonStyle(CardButtonStyle(kind: .primary))
                    .disabled(!walk.isAnswered)
            }
        }
    }

    private var isLastItem: Bool {
        walk.step == question.items.count - 1
    }

    private func send() {
        guard let answer = walk.answer, !sending else {
            return
        }
        sending = true
        Task {
            if let notice = await model.answer(answer) {
                onNotice(notice)
            }
            sending = false
        }
    }
}
