import SwiftUI
import UniformTypeIdentifiers

// "Your Shiftbloom" (docs/SHIFTBLOOM-TRUST.md SB-04), Shiftbloom only: where the app opens when there is no
// plan (trial ended, lapsed, never subscribed after the first check-in, or the store couldn't be checked).
// Nobody is locked out of their own data: the always-free rows from ShiftbloomFree.features open their
// existing screens (read-only where 0.1 says so), Export and Delete are one tap away, and "See plans" opens a
// paywall that can be closed. The words come from YourShiftbloomCopy in BurnoutGuardCore/ShiftbloomTrust.swift.
// Bodies are kept small with typed helpers so the type checker stays fast.

struct YourShiftbloomView: View {
    @State private var showingPlans = false

    var body: some View {
        NavigationStack {
            List {
                YourShiftbloomStatus()
                FreeFeatureList()
                Section {
                    CrisisNotice()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                Section {
                    Button(YourShiftbloomCopy.seePlans) { showingPlans = true }
                        .buttonStyle(PrimaryButtonStyle())
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle(YourShiftbloomCopy.title)
        }
        .sheet(isPresented: $showingPlans) {
            PaywallView(onClose: { showingPlans = false })
        }
    }
}

/// The one status line, with "Try again" when the store couldn't be checked.
struct YourShiftbloomStatus: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @State private var checking = false

    var body: some View {
        let state: AccessState = subscriptions.accessState
        if let line = YourShiftbloomCopy.status(state) {
            Section {
                Text(line)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                if state == .offline {
                    Button(YourShiftbloomCopy.tryAgain, action: retry)
                        .disabled(checking)
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private func retry() {
        checking = true
        Task {
            await subscriptions.refreshEntitlement()
            checking = false
        }
    }
}

/// "Still free": one row per always-free feature, in the order of ShiftbloomFree.features.
struct FreeFeatureList: View {
    @Environment(AppModel.self) private var model
    @State private var exportDocument: JSONExportDocument?
    @State private var showingExporter = false
    @State private var confirmingDelete = false

    var body: some View {
        Section(YourShiftbloomCopy.freeHeading) {
            ForEach(ShiftbloomFree.features) { feature in
                FreeFeatureRow(feature: feature, export: export, delete: { confirmingDelete = true })
            }
        }
        .fileExporter(isPresented: $showingExporter, document: exportDocument,
                      contentType: .json, defaultFilename: "shiftbloom-export") { _ in
            exportDocument = nil
        }
        .confirmationDialog("Delete every check-in from this phone? This can't be undone.",
                            isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button(YourShiftbloomCopy.deleteRow, role: .destructive) { model.deleteAllData() }
        }
    }

    private func export() {
        exportDocument = JSONExportDocument(data: model.exportData())
        showingExporter = true
    }
}

/// One free feature: a row that opens its screen, or the Export and Delete buttons.
struct FreeFeatureRow: View {
    let feature: FreeFeature
    let export: () -> Void
    let delete: () -> Void
    @State private var showingCheckIn = false
    @State private var showingHardShift = false

    var body: some View {
        switch feature {
        case .checkIn:
            Button(rowTitle) { showingCheckIn = true }
                .sheet(isPresented: $showingCheckIn) { CheckInFlowView() }
        case .hardShift:
            Button(rowTitle) { showingHardShift = true }
                .sheet(isPresented: $showingHardShift) { HardShiftFlowView() }
        case .goodThings:
            NavigationLink(rowTitle) { FreeGoodThingsView() }
        case .roster:
            NavigationLink(rowTitle) { FreeScreen(title: rowTitle) { MyShiftsCard(readOnly: true) } }
        case .licenses:
            NavigationLink(rowTitle) { FreeLicensesView() }
        case .history:
            NavigationLink(rowTitle) { FreeHistoryView() }
        case .settings:
            NavigationLink(rowTitle) { SettingsView(pushed: true) }
        case .exportDelete:
            Button(YourShiftbloomCopy.exportRow, action: export)
            Button(YourShiftbloomCopy.deleteRow, role: .destructive, action: delete)
        }
    }

    private var rowTitle: String { feature.homeRows.first ?? "" }
}

/// A free screen: its content in a scroll view, with the app's background.
private struct FreeScreen<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Three good things: write, see past entries and its reminder, all free.
private struct FreeGoodThingsView: View {
    @State private var navigation = NurseNavigation()

    var body: some View {
        FreeScreen(title: ThreeGoodThings.title) {
            ThreeGoodThingsSection()
        }
        .environment(navigation)
        .sheet(isPresented: $navigation.writingGoodThings) {
            ThreeGoodThingsEntrySheet()
        }
    }
}

/// The license list and each detail, read-only. Reminders already set keep firing.
private struct FreeLicensesView: View {
    @State private var open: CredentialRoute?

    var body: some View {
        FreeScreen(title: CredentialText.title) {
            CredentialsCard(open: $open, readOnly: true)
        }
        .navigationDestination(item: $open) { route in
            CredentialDetailView(id: route.id, readOnly: true)
        }
    }
}

/// Trends (Day strain) and burnout map results, read-only.
private struct FreeHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        FreeScreen(title: FreeFeature.history.homeRows.first ?? "") {
            if !model.nurseMapResults.isEmpty {
                MapScoreLines(results: model.nurseMapResults)
                    .card()
            }
            TrendsContent()
        }
    }
}

/// The one row shown on a read-only screen instead of edit buttons: "Editing is part of a Shiftbloom plan."
/// with "See plans", which opens a paywall that can be closed.
struct ReadOnlyPlansRow: View {
    @State private var showingPlans = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(YourShiftbloomCopy.readOnlyLine)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button(YourShiftbloomCopy.seePlans) { showingPlans = true }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
        }
        .sheet(isPresented: $showingPlans) {
            PaywallView(onClose: { showingPlans = false })
        }
    }
}

/// "Your score: 54 (Full check, Nov 28)." and, when the previous whole score differs,
/// "It was 56 on your Quick check on Nov 20." (docs/SHIFTBLOOM-TRUST.md SB-02a).
struct MapScoreLines: View {
    let results: [NurseMapResult]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(NurseMap.scoreLines(results), id: \.self) { line in
                Text(line)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
