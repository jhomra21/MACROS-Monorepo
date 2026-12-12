import SwiftUI

/// The tappable servings or grams value beside a stepper. Tapping it clears the field and shows the current amount as
/// the prompt, so a blank field means "unchanged". The owner keeps the editor and focus so its stepper and mode picker
/// can end typing before they act.
struct QuantityAmountField: View {
    let mode: QuantityMode
    let amount: Double
    @Binding var editor: QuantityTypedEditor
    var isFocused: FocusState<Bool>.Binding
    let onChange: (Double) -> Void
    /// The camera card's stepper row is 32 pt tall and its footer sits right below, so the card asks for a matching field.
    var minHeight: CGFloat = 44

    private var title: String { mode == .servings ? "Servings" : "Grams" }

    var body: some View {
        HStack(spacing: 4) {
            TextField(title, text: $editor.text, prompt: Text(editor.prompt))
                .focused(isFocused)
                .numericKeyboard()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(minWidth: 48, maxWidth: 96)
                .accessibilityLabel("\(title) amount")
                .accessibilityHint("Type an exact amount")
                .accessibilityIdentifier("quantity-amount-field")
            if mode == .grams {
                Text("g")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: minHeight)
        .background(.quaternary, in: Capsule())
        .contentShape(Capsule())
        .onTapGesture { isFocused.wrappedValue = true }
        .onAppear { editor.show(amount) }
        .onChange(of: amount) { _, newAmount in editor.show(newAmount) }
        .onChange(of: mode) { _, _ in editor.show(amount) }
        .onChange(of: editor.text) { _, _ in
            guard editor.isEditing else { return }
            onChange(editor.amountWhileTyping(mode: mode))
        }
        .onChange(of: isFocused.wrappedValue) { _, focused in
            if focused {
                editor.begin(amount: amount)
            } else if let kept = editor.finish(mode: mode) {
                onChange(kept)
            }
        }
        // The decimal pad has no return key.
        .toolbar {
            if isFocused.wrappedValue {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isFocused.wrappedValue = false }
                }
            }
        }
        .onChange(of: editor.issue) { _, issue in
            guard let issue else { return }
            AccessibilityNotification.Announcement(QuantityInput.message(for: issue, mode: mode)).post()
        }
    }
}

struct QuantityAmountIssueText: View {
    let issue: QuantityInputIssue
    let mode: QuantityMode

    var body: some View {
        Text(QuantityInput.message(for: issue, mode: mode))
            .font(.footnote)
            .foregroundStyle(.red)
            .accessibilityIdentifier("quantity-amount-error")
    }
}
