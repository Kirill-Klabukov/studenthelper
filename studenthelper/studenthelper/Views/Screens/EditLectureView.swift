import SwiftUI

struct EditLectureView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var notes: String
    @State private var language: SupportedLanguage

    let onSave: (String, String, SupportedLanguage) async -> Void

    init(
        lecture: Lecture,
        onSave: @escaping (String, String, SupportedLanguage) async -> Void
    ) {
        _title = State(initialValue: lecture.title)
        _notes = State(initialValue: lecture.notes)
        _language = State(initialValue: lecture.language)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Lecture") {
                    TextField("Lecture title", text: $title)
                    Picker("Language", selection: $language) {
                        ForEach(SupportedLanguage.allCases) { item in
                            Text(item.displayName).tag(item)
                        }
                    }
                }

                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(4...10)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackgroundView())
            .navigationTitle("Edit Lecture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await onSave(
                                title.trimmingCharacters(in: .whitespacesAndNewlines),
                                notes.trimmingCharacters(in: .whitespacesAndNewlines),
                                language
                            )
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}
