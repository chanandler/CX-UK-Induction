import SwiftUI
import SwiftData
import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - UIKit Share Sheet Wrapper
#if canImport(UIKit)
struct ActivityView: UIViewControllerRepresentable {
    var activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

// MARK: - About
struct AboutView: View {
    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""

        if build.isEmpty {
            return "Version \(version)"
        }

        return "Version \(version) (Build \(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        Image(systemName: "building.2.crop.circle.fill")
                            .font(.system(size: 58))
                            .foregroundStyle(.white)
                            .padding(18)
                            .background(Color.cemexBlue, in: Circle())

                        Text(String(localized: "about.app_name"))
                            .font(.title.bold())
                            .multilineTextAlignment(.center)

                        Text(versionText)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 12) {
                        Label(String(localized: "about.privacy.title"), systemImage: "lock.shield.fill")
                            .font(.headline)
                            .foregroundStyle(Color.cemexBlue)

                        Text(String(localized: "about.privacy.message"))
                            .font(.body)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.cemexBlue.opacity(0.35), lineWidth: 1)
                    )

                    Text(String(localized: "welcome.about.description"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 8)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(String(localized: "about.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Settings / Auto-Checkout
struct AutoCheckoutSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var enabled: Bool
    @Binding var hour: Int
    @Binding var minute: Int
    @Binding var autoBackupEnabled: Bool
    @Binding var autoReturnPagersOnAutoCheckout: Bool
    var onManualBackup: () -> Void
    var onImportCSV: () -> Void
    var onLockAdminSession: () -> Void
    var onOpenAnalytics: () -> Void
    var existingBackups: [URL]
    var onOpenPreRegistrationAdmin: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "settings.section.auto_checkout")) {
                    Toggle(String(localized: "settings.auto_checkout.enable"), isOn: $enabled)
                    Picker(String(localized: "settings.auto_checkout.time"), selection: fixedTimeSelectionBinding) {
                        Text(String(localized: "settings.auto_checkout.time.5am")).tag(0)
                        Text(String(localized: "settings.auto_checkout.time.6am")).tag(1)
                        Text(String(localized: "settings.auto_checkout.time.7am")).tag(2)
                    }
                    .pickerStyle(.segmented)
                    Toggle(String(localized: "settings.auto_checkout.return_all_pagers"), isOn: $autoReturnPagersOnAutoCheckout)
                        .tint(.red)
                }
                Section(String(localized: "settings.section.backups")) {
                    Toggle(String(localized: "settings.backups.enable_daily"), isOn: $autoBackupEnabled)
                    Button(String(localized: "settings.backups.backup_now"), action: onManualBackup)
                    Button(String(localized: "settings.backups.import_csv"), action: onImportCSV)
                    if existingBackups.isEmpty {
                        Text(String(localized: "settings.backups.none_found")).foregroundStyle(.secondary)
                    } else {
                        ForEach(existingBackups, id: \.self) { url in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(url.lastPathComponent)
                                        .font(.body.weight(.medium))
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Text(backupMetadataSummary(for: url))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 8)
                                backupQuickActions(for: url)
                            }
                        }
                    }
                }
                Section(String(localized: "settings.section.admin")) {
                    Button(String(localized: "settings.admin.open_analytics"), action: onOpenAnalytics)
                    Button(String(localized: "settings.admin.preregistration_admin"), action: onOpenPreRegistrationAdmin)
                    Button(String(localized: "settings.admin.lock_session"), action: onLockAdminSession)
                }
            }
            .navigationTitle(String(localized: "settings.title"))
        }
    }

    private var fixedTimeSelectionBinding: Binding<Int> {
        Binding<Int>(
            get: {
                switch (hour, minute) {
                case (5, 0): return 0
                case (6, 0): return 1
                case (7, 0): return 2
                default:
                    // Snap unknown values to the closest valid option (default to 5:00 AM)
                    return 0
                }
            },
            set: { newValue in
                switch newValue {
                case 0: hour = 5; minute = 0
                case 1: hour = 6; minute = 0
                case 2: hour = 7; minute = 0
                default: hour = 5; minute = 0
                }
            }
        )
    }

    @ViewBuilder
    private func backupQuickActions(for url: URL) -> some View {
        HStack(spacing: 14) {
            Button {
                openBackup(url)
            } label: {
                Image(systemName: "arrow.up.right.square")
                    .imageScale(.medium)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "settings.backups.action.open"))

            ShareLink(item: url) {
                Image(systemName: "square.and.arrow.up")
                    .imageScale(.medium)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "settings.backups.action.share"))
        }
        .foregroundStyle(colorScheme == .dark ? Color.white : Color.cemexBlue)
    }

    private func backupMetadataSummary(for url: URL) -> String {
        let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])

        let dateString = values?.contentModificationDate.map { Self.backupDateFormatter.string(from: $0) }
            ?? String(localized: "settings.backups.unknown_date")

        let sizeString: String
        if let fileSize = values?.fileSize {
            sizeString = Self.byteCountFormatter.string(fromByteCount: Int64(fileSize))
        } else {
            sizeString = String(localized: "settings.backups.unknown_size")
        }

        return String(
            format: String(localized: "settings.backups.meta_template"),
            dateString,
            sizeString
        )
    }

    private func openBackup(_ url: URL) {
        #if canImport(UIKit)
        UIApplication.shared.open(url)
        #endif
    }

    private static let backupDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private static let byteCountFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        formatter.includesUnit = true
        return formatter
    }()
}

// MARK: - Leaving Search Sheet
struct LeavingSearchSheet: View {
    var activeVisitors: [Visitor]
    var onCheckedOut: (Visitor) -> Void

    var body: some View {
        NavigationStack {
            List(activeVisitors, id: \.id) { v in
                HStack {
                    VStack(alignment: .leading) {
                        Text("\(v.firstName) \(v.lastName)")
                        Text(v.company).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        #if canImport(UIKit)
                        let generator = UINotificationFeedbackGenerator()
                        generator.prepare()
                        generator.notificationOccurred(.success)
                        #endif
                        onCheckedOut(v)
                    } label: {
                        Text(String(localized: "leaving.action.checkout"))
                    }
                }
            }
            .navigationTitle(String(localized: "leaving.title"))
        }
    }
}

// MARK: - Sign In Book
struct SignInBookView: View {
    var activeVisitors: [Visitor]
    var onDone: () -> Void
    var onCheckedOut: (Visitor) -> Void
    @State private var pendingCheckout: Visitor?

    var body: some View {
        NavigationStack {
            List {
                Section(String(localized: "signin_book.section.current")) {
                    if activeVisitors.isEmpty {
                        Text(String(localized: "signin_book.empty.active"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(activeVisitors, id: \.id) { visitor in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(visitor.fullName)
                                    Text(visitor.company)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    pendingCheckout = visitor
                                } label: {
                                    Text(String(localized: "signin_book.action.checkout"))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "signin_book.title"))
        }
        .alert(String(localized: "signin_book.alert.confirm_checkout.title"), isPresented: checkoutConfirmationBinding) {
            Button(String(localized: "common.cancel"), role: .cancel) { pendingCheckout = nil }
            Button(String(localized: "signin_book.alert.confirm_checkout.confirm"), role: .destructive) {
                #if canImport(UIKit)
                let generator = UINotificationFeedbackGenerator()
                generator.prepare()
                generator.notificationOccurred(.success)
                #endif
                if let pendingCheckout {
                    onCheckedOut(pendingCheckout)
                }
                pendingCheckout = nil
            }
        } message: {
            Text(String(format: String(localized: "signin_book.alert.confirm_checkout.message_template"), pendingCheckout?.fullName ?? String(localized: "signin_book.placeholder.visitor")))
        }
    }

    private var checkoutConfirmationBinding: Binding<Bool> {
        Binding(
            get: { pendingCheckout != nil },
            set: { if !$0 { pendingCheckout = nil } }
        )
    }
}

// MARK: - Fire Alarm Roll Call
struct FireAlarmRollCallView: View {
    var visitors: [Visitor]
    var onDone: () -> Void
    var onCheckOut: (Visitor) -> Void
    var onQuickSignIn: (Visitor) -> Void

    @State private var recentlySignedOut: Set<UUID> = []
    @State private var recentlySignedOutVisitors: [Visitor] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Label("\(visitors.count)", systemImage: "person.2.fill")
                            .font(.title2.bold())
                        Spacer()
                        Text(String(localized: "rollcall.currently_signed_in"))
                            .foregroundStyle(.secondary)
                    }
                }

                Section(String(localized: "rollcall.section.visitors")) {
                    if visitors.isEmpty {
                        Text(String(localized: "rollcall.empty.active"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(visitors, id: \.id) { visitor in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(visitor.fullName)
                                    .font(.headline)
                                Text(String(format: String(localized: "admin.visitor.company_visiting_template"), visitor.company, visitor.visiting))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                HStack {
                                    if !visitor.badgeNumber.isEmpty {
                                        Label(String(format: String(localized: "rollcall.badge_template"), visitor.badgeNumber), systemImage: "lanyardcard")
                                    }
                                    if !visitor.carRegistration.isEmpty {
                                        Label(visitor.carRegistration, systemImage: "car.fill")
                                    }
                                    if let pager = visitor.pagerNumber, !pager.isEmpty {
                                        Label(String(format: String(localized: "rollcall.pager_template"), pager), systemImage: "dot.radiowaves.left.and.right")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)

                                HStack(spacing: 8) {
                                    Button(String(localized: "rollcall.action.mark_out")) {
                                        #if canImport(UIKit)
                                        let generator = UINotificationFeedbackGenerator()
                                        generator.prepare()
                                        generator.notificationOccurred(.success)
                                        #endif
                                        // Keep a local snapshot so we can offer instant sign-in even after the active list updates
                                        if !recentlySignedOut.contains(visitor.id) {
                                            recentlySignedOutVisitors.append(visitor)
                                        }
                                        onCheckOut(visitor)
                                        recentlySignedOut.insert(visitor.id)
                                    }
                                    .buttonStyle(.borderedProminent)

                                    if recentlySignedOut.contains(visitor.id) {
                                        Button(String(localized: "rollcall.action.sign_in_instantly")) {
                                            onQuickSignIn(visitor)
                                            recentlySignedOut.remove(visitor.id)
                                        }
                                        .buttonStyle(.bordered)
                                    }
                                }
                                .padding(.top, 4)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                }

                Section(String(localized: "rollcall.section.recently_signed_out")) {
                    if recentlySignedOutVisitors.isEmpty {
                        Text(String(localized: "rollcall.empty.recent"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(recentlySignedOutVisitors, id: \.id) { v in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(v.fullName)
                                    .font(.headline)
                                Text(String(format: String(localized: "admin.visitor.company_visiting_template"), v.company, v.visiting))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 8) {
                                    Button(String(localized: "rollcall.action.sign_in_instantly")) {
                                        onQuickSignIn(v)
                                        recentlySignedOut.remove(v.id)
                                        recentlySignedOutVisitors.removeAll { $0.id == v.id }
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                                .padding(.top, 4)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "rollcall.title"))
        }
    }
}

// MARK: - Staff Car Pager Issue
struct StaffCarPagerSheet: View {
    var usedPagers: Set<String>
    var availablePagerRange: ClosedRange<Int>
    var onIssue: (_ firstName: String, _ lastName: String, _ carRegistration: String, _ pagerNumber: String) -> Void
    var onCancel: () -> Void

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var carRegistration = ""
    @State private var selectedPager = ""
    @State private var hasAttemptedSave = false

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "pagers.section.staff_member")) {
                    TextField(String(localized: "common.first_name"), text: $firstName)
                        .textInputAutocapitalization(.words)
                    TextField(String(localized: "common.last_name"), text: $lastName)
                        .textInputAutocapitalization(.words)
                    TextField(String(localized: "common.car_registration"), text: carRegistrationBinding)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Text(String(localized: "pagers.hint.issue_button"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if hasRequiredInputs {
                    Section {
                        Button(action: {
                            hasAttemptedSave = true
                            if isValid {
                                onIssue(firstName, lastName, carRegistration, selectedPager)
                            }
                        }) {
                            Text(String(localized: "pagers.action.issue"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                Section(String(localized: "pagers.section.pager")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                        ForEach(availablePagerRange, id: \.self) { pager in
                            let tag = String(pager)
                            let isTaken = usedPagers.contains(tag)
                            let isSelected = selectedPager == tag
                            Button {
                                if !isTaken { selectedPager = tag }
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(isTaken ? Color.red : Color.green)
                                        .frame(width: 10, height: 10)
                                    Text(String(format: String(localized: "pagers.number_template"), pager))
                                    if isSelected {
                                        Spacer()
                                        Image(systemName: "checkmark")
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(isSelected ? Color.blue.opacity(0.18) : Color(.systemGray6))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 1.5)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(isTaken)
                            .opacity(isTaken ? 0.45 : 1)
                        }
                    }
                }

                if hasAttemptedSave && !isValid {
                    Section {
                        Text(String(localized: "pagers.error.required_fields"))
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(String(localized: "pagers.title.issue"))
        }
    }

    private var isValid: Bool {
        hasRequiredInputs &&
        !usedPagers.contains(selectedPager)
    }

    private var hasRequiredInputs: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !carRegistration.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !selectedPager.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var carRegistrationBinding: Binding<String> {
        Binding(
            get: { carRegistration },
            set: { newValue in
                carRegistration = String(newValue.uppercased().filter { $0.isNumber || ("A"..."Z").contains(String($0)) })
            }
        )
    }
}

// MARK: - Return Pagers
struct ReturnPagersSheet: View {
    var activeIssues: [StaffPagerIssue]
    var onReturn: (StaffPagerIssue) -> Void
    var onDone: () -> Void

    var body: some View {
        NavigationStack {
            List {
                if activeIssues.isEmpty {
                    Text(String(localized: "pagers.empty.issued"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(activeIssues, id: \.id) { issue in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(issue.fullName)
                                Text(String(format: String(localized: "pagers.car_pager_template"), issue.carRegistration, issue.pagerNumber))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(String(localized: "pagers.action.mark_returned")) {
                                onReturn(issue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "pagers.title.return"))
        }
    }
}

// MARK: - Pre-Registered List
struct PreRegisteredListView: View {
    var preRegisteredVisitors: [PreRegisteredVisitor]
    var onSelect: (PreRegisteredVisitor) -> Void
    var onSelectWithCar: (PreRegisteredVisitor, String) -> Void
    @State private var searchText = ""
    @State private var selectedForCar: PreRegisteredVisitor?
    @State private var carRegistration = ""

    var body: some View {
        NavigationStack {
            List {
                if filteredVisitors.isEmpty {
                    Text(String(localized: "prereg.empty.list"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredVisitors, id: \.id) { visitor in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(visitor.fullName)
                                .font(.headline)
                            Text(String(format: String(localized: "admin.visitor.company_visiting_template"), visitor.company, visitor.visiting))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if let visitDate = visitor.visitDate {
                                Text(String(format: String(localized: "prereg.visit_date.template"), Self.dateOnlyFormatter.string(from: visitDate)))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(String(localized: "prereg.visit_date.not_set"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack {
                                Button(String(localized: "prereg.action.sign_in")) { onSelect(visitor) }
                                    .buttonStyle(.borderedProminent)
                                Button(String(localized: "prereg.action.sign_in_with_car")) {
                                    selectedForCar = visitor
                                    carRegistration = visitor.carRegistration
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(String(localized: "prereg.title"))
            .searchable(text: $searchText, prompt: "Search pre-registered visitors")
            .sheet(item: $selectedForCar) { visitor in
                NavigationStack {
                    Form {
                        Section(visitor.fullName) {
                            TextField(String(localized: "common.car_registration"), text: carRegistrationBinding)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                        }
                    }
                    .navigationTitle(String(localized: "common.car_registration"))
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(String(localized: "common.cancel")) { selectedForCar = nil }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(String(localized: "common.continue")) {
                                onSelectWithCar(visitor, carRegistration)
                                selectedForCar = nil
                            }
                            .disabled(carRegistration.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
        }
    }

    private var filteredVisitors: [PreRegisteredVisitor] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base: [PreRegisteredVisitor]
        if query.isEmpty {
            base = preRegisteredVisitors
        } else {
            base = preRegisteredVisitors.filter {
                $0.fullName.lowercased().contains(query) ||
                $0.company.lowercased().contains(query) ||
                $0.visiting.lowercased().contains(query)
            }
        }
        return base.sorted { a, b in
            switch (a.visitDate, b.visitDate) {
            case let (da?, db?):
                if da != db { return da < db } // earlier dates first
                return a.fullName.lowercased() < b.fullName.lowercased()
            case (.some, nil):
                return true  // a has a date, b does not — a first
            case (nil, .some):
                return false // b has a date, a does not — b first
            case (nil, nil):
                return a.fullName.lowercased() < b.fullName.lowercased()
            }
        }
    }

    private var carRegistrationBinding: Binding<String> {
        Binding(
            get: { carRegistration },
            set: { newValue in
                carRegistration = String(newValue.uppercased().filter { $0.isNumber || ("A"..."Z").contains(String($0)) })
            }
        )
    }

    private static let dateOnlyFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df
    }()
}

// MARK: - Pre-Registration Admin
struct PreRegistrationAdminView: View {
    var preRegisteredVisitors: [PreRegisteredVisitor]
    var onAdd: (_ firstName: String, _ lastName: String, _ company: String, _ visiting: String, _ badgeNumber: String, _ visitDate: Date) -> Bool
    var onDelete: (PreRegisteredVisitor) -> Void
    var onDone: () -> Void

    @Environment(VisitorStore.self) private var store
    @State private var showLocalError = false
    @State private var badgeConflict = false
    @State private var localErrorMessage = ""

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var company = ""
    @State private var visiting = ""
    @State private var badgeNumber = ""
    @State private var visitDate = Date()
    @State private var hasAttemptedSave = false
    private let badgeConflictMessage = String(localized: "prereg.admin.badge_conflict")
    private let genericAddFailureMessage = String(localized: "prereg.admin.add_failed")

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "prereg.admin.new_visitor_section")) {
                    TextField(String(localized: "common.first_name"), text: $firstName)
                        .textInputAutocapitalization(.words)
                    TextField(String(localized: "common.last_name"), text: $lastName)
                        .textInputAutocapitalization(.words)
                    TextField(String(localized: "common.company"), text: $company)
                        .textInputAutocapitalization(.words)
                    TextField(String(localized: "common.visiting"), text: $visiting)
                        .textInputAutocapitalization(.words)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField(String(localized: "common.badge_number"), text: badgeBinding)
                            .keyboardType(.numberPad)
                            .padding(.horizontal, 0)
                            .background(Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(badgeConflict ? Color.red : Color.clear, lineWidth: badgeConflict ? 1.5 : 0)
                            )
                            .onChange(of: badgeNumber) { _, _ in
                                // Clear highlight on any edit; validation will re-trigger on Add
                                if badgeConflict { badgeConflict = false }
                            }
                        if badgeConflict {
                            Text(String(localized: "prereg.admin.badge_conflict"))
                                .font(.caption2)
                                .foregroundStyle(.red)
                        }
                    }
                    DatePicker(String(localized: "prereg.admin.date_of_visit"), selection: $visitDate, displayedComponents: .date)
                    if hasAttemptedSave && !isValid {
                        Text(String(localized: "prereg.admin.required_fields"))
                            .foregroundStyle(.red)
                    }
                    Button(String(localized: "prereg.admin.add_button")) {
                        hasAttemptedSave = true
                        guard isValid else { return }

                        // Local badge conflict validation: same date and same badge number already allocated
                        let sameDay = Calendar.current.startOfDay(for: visitDate)
                        let normalizedEnteredBadge = normalizedBadgeValue(badgeNumber)
                        let conflict = preRegisteredVisitors.contains { v in
                            guard !normalizedEnteredBadge.isEmpty else { return false }
                            let normalizedExistingBadge = normalizedBadgeValue(v.badgeNumber)
                            guard !normalizedExistingBadge.isEmpty else { return false }
                            guard let vDate = v.visitDate else { return false }
                            let vDay = Calendar.current.startOfDay(for: vDate)
                            return normalizedExistingBadge == normalizedEnteredBadge && vDay == sameDay
                        }

                        if conflict {
                            badgeConflict = true
                            localErrorMessage = badgeConflictMessage
                            showLocalError = true
                            return
                        }

                        if onAdd(firstName, lastName, company, visiting, badgeNumber, visitDate) {
                            clearForm()
                        } else {
                            // Show the underlying store error when available.
                            let message = store.lastError?.localizedDescription ?? genericAddFailureMessage
                            localErrorMessage = message
                            badgeConflict = message == badgeConflictMessage
                            showLocalError = true
                        }
                    }
                }

                Section(String(localized: "prereg.admin.current_section")) {
                    if preRegisteredVisitors.isEmpty {
                        Text(String(localized: "prereg.admin.none_found"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(preRegisteredVisitors, id: \.id) { visitor in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(visitor.fullName)
                                    .font(.headline)
                                Text(String(format: String(localized: "admin.visitor.company_visiting_template"), visitor.company, visitor.visiting))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                if !visitor.badgeNumber.isEmpty {
                                    Text(String(format: String(localized: "prereg.badge_template"), visitor.badgeNumber))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            let visitorsToDelete = offsets.map { preRegisteredVisitors[$0] }
                            for visitor in visitorsToDelete {
                                onDelete(visitor)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "prereg.admin.title"))
            .alert("Error", isPresented: $showLocalError) {
                Button(String(localized: "common.ok"), role: .cancel) { showLocalError = false }
            } message: {
                Text(localErrorMessage.isEmpty ? genericAddFailureMessage : localErrorMessage)
            }
        }
    }

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !company.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !visiting.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var badgeBinding: Binding<String> {
        Binding(
            get: { badgeNumber },
            set: { badgeNumber = $0.filter(\.isNumber) }
        )
    }

    private func normalizedBadgeValue(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func clearForm() {
        firstName = ""
        lastName = ""
        company = ""
        visiting = ""
        badgeNumber = ""
        visitDate = Date()
        hasAttemptedSave = false
    }
}

// MARK: - Returning Visitor Search
struct ReturningVisitorSearchView: View {
    var visitors: [Visitor]
    var onSelect: (Visitor) -> Void
    var onSelectWithCar: (Visitor, String) -> Void

    @State private var firstNameQuery = ""
    @State private var lastNameQuery = ""
    @State private var selectedForCar: Visitor?
    @State private var carRegistration = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "returning.section.search")) {
                    TextField(String(localized: "common.first_name"), text: $firstNameQuery)
                        .textInputAutocapitalization(.words)
                        .highlightedEntryFieldStyle()
                    TextField(String(localized: "common.last_name"), text: $lastNameQuery)
                        .textInputAutocapitalization(.words)
                        .highlightedEntryFieldStyle()
                }

                Section(String(localized: "returning.section.results")) {
                    if firstNameQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                        lastNameQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(String(localized: "returning.prompt.enter_name"))
                            .foregroundStyle(.secondary)
                    } else if filteredVisitors.isEmpty {
                        Text(String(localized: "returning.empty.no_results"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(filteredVisitors, id: \.id) { visitor in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(visitor.fullName)
                                    .font(.headline)
                                Text(String(format: String(localized: "admin.visitor.company_visiting_template"), visitor.company, visitor.visiting))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(String(format: String(localized: "returning.last_visit_template"), DateFormatter.mediumDateTime.string(from: visitor.checkIn)))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack {
                                    Button(String(localized: "returning.action.sign_in")) { onSelect(visitor) }
                                        .buttonStyle(.borderedProminent)
                                    Button(String(localized: "returning.action.sign_in_with_car")) {
                                        selectedForCar = visitor
                                        carRegistration = visitor.carRegistration
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "returning.title"))
            .sheet(item: $selectedForCar) { visitor in
                NavigationStack {
                    Form {
                        Section(visitor.fullName) {
                            TextField(String(localized: "common.car_registration"), text: carRegistrationBinding)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                        }
                    }
                    .navigationTitle(String(localized: "common.car_registration"))
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(String(localized: "common.cancel")) { selectedForCar = nil }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(String(localized: "common.continue")) {
                                onSelectWithCar(visitor, carRegistration)
                                selectedForCar = nil
                            }
                            .disabled(carRegistration.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
        }
    }

    private var filteredVisitors: [Visitor] {
        let archived = visitors.filter { $0.checkOut != nil }
        let f = firstNameQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let l = lastNameQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Require at least one non-empty query
        guard !f.isEmpty || !l.isEmpty else { return [] }

        let matches = archived.filter { v in
            let fn = v.firstName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let ln = v.lastName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let firstMatches = f.isEmpty || fn.contains(f)
            let lastMatches = l.isEmpty || ln.contains(l)
            return firstMatches && lastMatches
        }

        // Deduplicate by (first, last, company) keeping the most recent record by checkIn.
        // Including company avoids merging distinct people with the same name.
        var latestByName: [String: Visitor] = [:]
        for v in matches {
            let first = v.firstName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let last = v.lastName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let company = v.company.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let key = "\(first)|\(last)|\(company)"
            if let existing = latestByName[key] {
                if v.checkIn > existing.checkIn { latestByName[key] = v }
            } else {
                latestByName[key] = v
            }
        }
        let unique = Array(latestByName.values)
        return unique.sorted { a, b in
            if a.lastName.lowercased() != b.lastName.lowercased() { return a.lastName.lowercased() < b.lastName.lowercased() }
            if a.firstName.lowercased() != b.firstName.lowercased() { return a.firstName.lowercased() < b.firstName.lowercased() }
            return a.company.lowercased() < b.company.lowercased()
        }
    }

    private var carRegistrationBinding: Binding<String> {
        Binding(
            get: { carRegistration },
            set: { newValue in
                carRegistration = String(newValue.uppercased().filter { $0.isNumber || ("A"..."Z").contains(String($0)) })
            }
        )
    }
}

// MARK: - Import Confirmation
struct ImportConfirmationView: View {
    var summary: VisitorStore.ImportSummary
    var onConfirm: () -> Void
    var onCancel: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(String(localized: "import.confirmation.preview_title"))
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 10) {
                    summaryCard(
                        title: String(localized: "import.confirmation.imported"),
                        value: summary.imported,
                        tint: .green
                    )
                    summaryCard(
                        title: String(localized: "import.confirmation.skipped"),
                        value: summary.skipped,
                        tint: .orange
                    )
                    summaryCard(
                        title: String(localized: "import.confirmation.failed"),
                        value: summary.failed,
                        tint: .red
                    )
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    String(
                        format: String(localized: "import.confirmation.a11y_summary_template"),
                        summary.imported,
                        summary.skipped,
                        summary.failed
                    )
                )

                HStack(spacing: 12) {
                    Button(String(localized: "common.cancel"), action: onCancel)
                        .buttonStyle(.bordered)
                    Button(String(localized: "import.confirmation.confirm"), action: onConfirm)
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding()
            .navigationTitle(String(localized: "import.confirmation.title"))
        }
    }

    private func summaryCard(title: String, value: Int, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(value)")
                .font(.title2.bold())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

// MARK: - Induction Flow
struct InductionFlowView: View {
    var imageNames: [String]
    var visitorFirstName: String
    var visitorLastName: String
    var onComplete: (Bool) -> Void
    @State private var selectedIndex = 0
    @State private var showingSignatureSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if imageNames.isEmpty {
                    ContentUnavailableView(String(localized: "induction.no_content"), systemImage: "photo.on.rectangle.angled")
                } else {
                    TabView(selection: $selectedIndex) {
                        ForEach(Array(imageNames.enumerated()), id: \.offset) { index, imageName in
                            Image(imageName)
                                .resizable()
                                .scaledToFit()
                                .tag(index)
                                .padding()
                                .background(Color(.systemBackground))
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .automatic))

                    Text(String(format: String(localized: "induction.progress_template"), selectedIndex + 1, imageNames.count))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button(String(localized: "common.cancel"), role: .cancel) { onComplete(false) }
                    Spacer()
                    Button(selectedIndex == imageNames.count - 1 ? String(localized: "induction.tap_to_sign") : String(localized: "common.next")) {
                        if selectedIndex == imageNames.count - 1 {
                            showingSignatureSheet = true
                        } else {
                            selectedIndex += 1
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(imageNames.isEmpty)
                }
                .padding(.horizontal)
            }
            .navigationTitle(visitorFirstName.isEmpty ? String(localized: "induction.title") : String(format: String(localized: "induction.visitor_title_template"), visitorFirstName))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "common.cancel")) { onComplete(false) }
                }
            }
            .sheet(isPresented: $showingSignatureSheet) {
                InductionSignatureSheet(
                    visitorFirstName: visitorFirstName,
                    visitorLastName: visitorLastName,
                    onAgree: {
                        showingSignatureSheet = false
                        onComplete(true)
                    },
                    onCancel: {
                        showingSignatureSheet = false
                    }
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            .task {
                if imageNames.isEmpty {
                    onComplete(false)
                }
            }
        }
    }
}

private struct InductionSignatureSheet: View {
    var visitorFirstName: String
    var visitorLastName: String
    var onAgree: () -> Void
    var onCancel: () -> Void
    @State private var hasAppeared = false

    private var signatureName: String {
        let fullName = "\(visitorFirstName) \(visitorLastName)"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return fullName.isEmpty ? String(localized: "common.visitor") : fullName
    }

    private var signatureFont: Font {
        if UIFont(name: "BradleyHandITCTT-Bold", size: 58) != nil {
            return .custom("BradleyHandITCTT-Bold", size: 58)
        }
        if UIFont(name: "SnellRoundhand-Black", size: 58) != nil {
            return .custom("SnellRoundhand-Black", size: 58)
        }
        if UIFont(name: "MarkerFelt-Wide", size: 58) != nil {
            return .custom("MarkerFelt-Wide", size: 58)
        }
        return .system(size: 48, weight: .semibold, design: .serif)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image(systemName: "signature")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(.blue)
                    Text(String(localized: "induction.confirm_understanding"))
                        .font(.title.bold())
                    Text(String(localized: "induction.confirm_understanding_message"))
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: 12) {
                    Text(signatureName)
                        .font(signatureFont)
                        .minimumScaleFactor(0.45)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 28)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Color.secondary.opacity(0.35))
                                .frame(height: 1)
                                .padding(.horizontal, 24)
                                .padding(.bottom, 20)
                        }
                        .scaleEffect(hasAppeared ? 1 : 0.92)
                        .opacity(hasAppeared ? 1 : 0)

                    Text(String(localized: "induction.signature"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                VStack(spacing: 12) {
                    Button(String(localized: "induction.i_agree"), action: onAgree)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .frame(maxWidth: .infinity)

                    Button(String(localized: "common.cancel"), role: .cancel, action: onCancel)
                }
            }
            .padding(24)
            .navigationTitle(String(localized: "induction.signature"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "common.cancel"), role: .cancel, action: onCancel)
                }
            }
            .onAppear {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                    hasAppeared = true
                }
            }
        }
    }
}
