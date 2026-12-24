//
// EntryEditorScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds an income or expense, or edits an entry. Shown in a sheet.
struct EntryEditorScreen: View {
    var mode: EntryEditorMode

    @Environment(AppModel.self) private var app
    @Environment(\.leaveScreen) private var close

    /// The entry being edited, once loaded. A new one is `app.draft`.
    @State private var edited: EntryDraft?
    @State private var loadProblem: String?
    @State private var step = Step.form

    /// What the sheet shows. Only one sheet can be open, so picking and adding a contact take the form's place.
    private enum Step {
        case form
        case contacts
        case newContact
    }

    private var draft: EntryDraft? { if case .add = mode { app.draft } else { edited } }

    var body: some View {
        ZStack {
            if let draft {
                // The form stays below the other steps, so it keeps its place.
                EntryForm(draft: draft, onPickContact: { step = .contacts })
                    .opacity(step == .form ? 1 : 0)
                    .allowsHitTesting(step == .form)
                    .accessibilityHidden(step != .form)
                    .environment(\.leaveScreen, LeaveAction { leave() })
                switch step {
                case .form: EmptyView()
                case .contacts:
                    ContactPickerScreen(kind: draft.kind, selectedID: draft.contact?.id, onPick: pick, onAddNew: { step = .newContact })
                        .step { step = .form }
                case .newContact:
                    ContactEditorScreen(contactID: nil, onSaved: pick).step { step = .contacts }
                }
            } else {
                Screen("Edit entry") {
                    if let loadProblem { ErrorState(loadProblem) { Task { await load() } } } else { LoadingState("Loading the entry…") }
                }
            }
        }
        .motion(Motion.quick, value: step)
        .task { await prepare() }
    }

    /// Loads the entry to edit, or finds out where a new one is made.
    private func prepare() async {
        switch mode {
        case .add:
            let draft = app.draft
            draft.coordinate = await app.location.current()
        case .edit: await load()
        }
    }

    /// Loads the entry fresh, because saving replaces everything the server has.
    private func load() async {
        guard case let .edit(id) = mode, edited == nil else { return }
        loadProblem = nil
        do { edited = EntryDraft(editing: try await app.api.ledgerEntry(id: id)) } catch {
            if !Task.isCancelled { loadProblem = error.userMessage }
        }
    }

    /// Takes a contact and returns to the form.
    private func pick(_ contact: Contact) {
        Haptics.select()
        draft?.contact = contact
        step = .form
    }

    /// Closes the sheet, after a question when something would be lost.
    private func leave() {
        Task {
            if let draft, draft.hasChanges {
                guard await app.overlays.confirm("Leave without saving?", "What you filled in will be lost.", cancel: "Keep editing",
                                                 confirm: "Leave", isDestructive: true) else { return }
                draft.files.cancel()
            }
            close()
        }
    }
}

/// The form itself, for new and saved entries alike.
private struct EntryForm: View {
    @Bindable var draft: EntryDraft
    var onPickContact: () -> Void

    @Environment(AppModel.self) private var app
    @State private var problems = EntryProblems()
    @State private var isSaving = false
    @State private var isTyping = false

    private var isNew: Bool { draft.original == nil }

    var body: some View {
        ScrollViewReader { page in
            Screen(title, width: .form) {
                PaperCard {
                    VStack(spacing: 14) {
                        ContactField(contact: draft.contact, kind: draft.kind, problem: problems[.contact], action: onPickContact)
                            .id(EntryProblems.Field.contact)
                        AmountField(text: $draft.amountText, kind: draft.kind, problem: problems[.amount]).id(EntryProblems.Field.amount)
                        FieldRow("Date", problem: problems[.date]) { dateKey }.id(EntryProblems.Field.date)
                        PickerRow("Category", value: draft.category?.name, placeholder: "What was it for?", problem: problems[.category],
                                  action: pickCategory)
                            .id(EntryProblems.Field.category)
                    }
                }
                PaperCard {
                    VStack(spacing: 14) {
                        LabelsField(labels: draft.labels, action: pickLabels)
                        NoteField(text: $draft.note, prompt: "Anything worth remembering")
                    }
                }
                PaperCard { EntryFilesField(files: draft.files) }
            } bottom: {
                if isTyping {
                    Button("Done", action: hideKeyboard)
                        .buttonStyle(.pill(.plain, size: .big, fills: false))
                        .accessibilityIdentifier("keyboard-done")
                }
                Button(saveTitle) { Task { await save(page) } }
                    .buttonStyle(.pill(.main, size: .big))
                    .accessibilityIdentifier("entry-save")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in isTyping = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in isTyping = false }
        // A message has done its work once its field changes.
        .onChange(of: draft.contact) { problems[.contact] = nil }
        .onChange(of: draft.amountText) { problems[.amount] = nil }
        .onChange(of: draft.date) { problems[.date] = nil }
        .onChange(of: draft.category) { problems[.category] = nil }
    }

    /// What the sheet is for.
    private var title: String {
        isNew ? draft.kind.addTitle : draft.kind == .income ? "Edit Income" : "Edit Expense"
    }

    private var saveTitle: String {
        isTyping ? "Save" : isNew ? (draft.kind == .income ? "Save income" : "Save expense") : "Save changes"
    }

    /// The date, which says "Today" when it is.
    private var dateKey: some View {
        let isToday = Calendar.current.isDateInToday(draft.date)
        let day = draft.date.formatted(.dateTime.month(.abbreviated).day().year())
        return Button(action: pickDate) {
            HStack(spacing: 8) {
                Text(isToday ? "Today" : draft.date.formatted(.dateTime.weekday(.wide))).foregroundStyle(Theme.ink)
                Text(day).foregroundStyle(Theme.ink2)
                Spacer(minLength: 0)
                Image(systemName: "calendar").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
            }
            .type(Typography.field)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .fieldBox(hasError: problems[.date] != nil)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel("Date")
        .accessibilityValue(day)
        .accessibilityIdentifier("Date")
    }

    // MARK: Pickers

    /// Opens the calendar.
    private func pickDate() {
        Task { if let day = await app.overlays.pickDate(draft.date) { draft.setDay(day) } }
    }

    /// Offers the categories of this type, and creates one that is missing.
    private func pickCategory() {
        Task {
            guard var known = await fetch({ try await app.api.categories(draft.kind) }) else { return }
            let options = known.map { PickerOption(value: $0.id, label: $0.name) }
            let picked = await app.overlays.pickOne("Category", options: options, selected: draft.category?.id, addNew: AddNew("category") { name in
                guard let new = await fetch({ try await app.api.createCategory(name: name, kind: draft.kind) }) else { return nil }
                known.append(new)
                return PickerOption(value: new.id, label: new.name)
            })
            if let category = known.first(where: { $0.id == picked }) { draft.category = category }
        }
    }

    /// Offers all labels, and creates those that are missing.
    private func pickLabels() {
        Task {
            guard var known = await fetch({ try await app.api.labels() }) else { return }
            let options = known.map { PickerOption(value: $0.id, label: $0.name) }
            let picked = await app.overlays.pickMany("Labels", options: options, selected: Set(draft.labels.map(\.id)), addNew: AddNew("label") { name in
                guard let new = await fetch({ try await app.api.createLabel(name: name) }) else { return nil }
                known.append(new)
                return PickerOption(value: new.id, label: new.name)
            })
            if let picked { draft.labels = picked.compactMap { id in known.first { $0.id == id } } }
        }
    }

    /// Runs a call and says why when it fails.
    private func fetch<Value>(_ call: () async throws -> Value) async -> Value? {
        do { return try await call() } catch {
            await app.overlays.message("Oops!", error.userMessage)
            return nil
        }
    }

    // MARK: Saving

    /// Saves the entry. A second tap while saving is ignored, or the entry would be added twice.
    private func save(_ page: ScrollViewProxy) async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        hideKeyboard()
        problems = EntryProblems()
        if let problem = draft.amountProblem() {
            problems[.amount] = problem
            return reveal(page)
        }
        if draft.files.isSending {
            await app.overlays.withLoading("Finishing your files…") { await draft.files.finish() }
        }
        let missing = draft.files.failures.count
        if missing > 0 {
            let text = missing == 1 ? "One file could not be added." : "\(missing) files could not be added."
            guard await app.overlays.confirm(missing == 1 ? "Save without it?" : "Save without them?", text, cancel: "Go back", confirm: "Save anyway") else { return }
        }
        do {
            try await app.overlays.withLoading("Saving…") {
                let request = draft.request(accountID: try app.api.accountID())
                if isNew { try await app.api.createLedgerEntry(request) } else { try await app.api.updateLedgerEntry(request) }
            }
            if isNew { app.entryCreated() } else { app.entryUpdated() }
        } catch {
            let (fields, rest) = EntryProblems.read(error)
            problems = fields
            reveal(page)
            if let rest { await app.overlays.message("Oops!", rest) }
        }
    }

    /// Scrolls to the first field with a message.
    private func reveal(_ page: ScrollViewProxy) {
        guard let field = problems.first else { return }
        Haptics.warning()
        Motion.animate(Motion.sheet) { page.scrollTo(field, anchor: .center) }
    }

    /// Ends typing. The number pad has no key for it.
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

/// Who the entry is with: a field that asks, or a card with the chosen contact.
private struct ContactField: View {
    var contact: Contact?
    var kind: EntryKind
    var problem: String?
    var action: () -> Void

    var body: some View {
        if let contact {
            FieldRow("Contact", problem: problem) {
                HStack(spacing: 11) {
                    Avatar(name: contact.displayName, url: contact.avatarURL)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contact.displayName).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(2)
                            .accessibilityIdentifier("contact-name")
                        if !contact.name.isEmpty, !contact.personName.isEmpty {
                            Text(contact.personName).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    Button("Change", action: action)
                        .buttonStyle(.pill(size: .small))
                        .fixedSize()
                        .accessibilityLabel("Change contact")
                        .accessibilityIdentifier("contact-change")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 60)
                .fieldBox(hasError: problem != nil)
            }
        } else {
            PickerRow("Contact", value: nil, placeholder: kind == .income ? "Who paid you?" : "Who got paid?", icon: "person.crop.square",
                      problem: problem, action: action)
        }
    }
}

/// The chosen labels as chips. The whole field opens the picker.
private struct LabelsField: View {
    var labels: [LedgerLabel]
    var action: () -> Void

    var body: some View {
        if labels.isEmpty {
            PickerRow("Labels", value: nil, placeholder: "None", icon: "tag", action: action)
        } else {
            FieldRow("Labels") {
                Button(action: action) {
                    HStack(spacing: 8) {
                        WrapRow(spacing: 6, lineSpacing: 6) { ForEach(labels) { LabelChip($0.name) } }
                        Spacer(minLength: 0)
                        Image(systemName: "tag").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(minHeight: 52)
                    .fieldBox()
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityLabel("Labels")
                .accessibilityValue(labels.map(\.name).joined(separator: ", "))
                .accessibilityIdentifier("Labels")
            }
        }
    }
}
