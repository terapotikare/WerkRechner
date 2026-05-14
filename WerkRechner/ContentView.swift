import SwiftUI
import Foundation
import UIKit

enum AppSection: String, CaseIterable {
    case calculator = "Rechner"
    case prices = "MwSt"
    case units = "Einheiten"
    case history = "Verlauf"

    var icon: String {
        switch self {
        case .calculator: "function"
        case .prices: "percent"
        case .units: "arrow.left.arrow.right"
        case .history: "clock.arrow.circlepath"
        }
    }
}

struct TapeEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let expression: String
    let result: Double
    let date: Date
}

struct UnitCategory: Identifiable {
    let id: String
    let title: String
    let units: [String: Double]
    var kind: UnitConversionKind = .linear
}

enum UnitConversionKind {
    case linear
    case fuelConsumption
}

private let unitCategories: [UnitCategory] = [
    UnitCategory(id: "length", title: "Länge", units: ["mm": 0.001, "cm": 0.01, "m": 1, "km": 1000]),
    UnitCategory(id: "area", title: "Fläche", units: ["mm²": 0.000001, "cm²": 0.0001, "m²": 1, "ha": 10000, "km²": 1_000_000]),
    UnitCategory(id: "volume", title: "Volumen", units: ["ml": 0.001, "l": 1, "m³": 1000]),
    UnitCategory(id: "consumption", title: "Verbrauch", units: ["l/100 km": 1, "km/l": 1, "mpg": 1], kind: .fuelConsumption),
    UnitCategory(id: "mass", title: "Gewicht", units: ["g": 0.001, "kg": 1, "t": 1000]),
    UnitCategory(id: "power", title: "Leistung", units: ["W": 1, "kW": 1000, "PS": 735.49875, "hp": 745.699872]),
    UnitCategory(id: "pressure", title: "Druck", units: ["Pa": 1, "kPa": 1000, "bar": 100000, "psi": 6894.757293]),
    UnitCategory(id: "torque", title: "Drehmoment", units: ["N·m": 1, "lbf·ft": 1.3558179483, "kgf·m": 9.80665])
]

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedSection: AppSection = .calculator
    @State private var expression = ""
    @State private var displayResult = "Bereit"
    @State private var errorText = ""
    @State private var angleMode: AngleMode = .degrees
    @State private var memoryValue = 0.0
    @State private var toastMessage = ""
    @State private var tape: [TapeEntry] = []
    @State private var showClearHistoryConfirmation = false
    @AppStorage("werkrechner.paperTape") private var storedTape = ""

    @State private var vatMode: VatMode = .gross
    @State private var vatRate = 19.0
    @State private var vatAmountText = "119,00"
    @State private var invoiceText = "1.250,00"
    @State private var skontoText = "2"
    @State private var listPriceText = "499,00"
    @State private var discountText = "10"
    @State private var costText = "80,00"
    @State private var saleText = "120,00"

    @State private var selectedUnitCategory = unitCategories[1]
    @State private var sourceUnit = "m²"
    @State private var targetUnit = "ha"
    @State private var unitValueText = "1.250"

    private let keyRows = [
        ["7", "8", "9", "÷"],
        ["4", "5", "6", "×"],
        ["1", "2", "3", "−"],
        ["0", ",", "=", "+"]
    ]

    private let scienceRows = [
        ["sin", "cos", "tan", "√"],
        ["ln", "log", "^", "π"],
        ["(", ")", "%", "±"]
    ]
    private let maxExpressionLength = 120

    private var contentMaxWidth: CGFloat {
        horizontalSizeClass == .regular ? 720 : .infinity
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "F4F7F5"), Color(hex: "EAF1ED")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 8) {
                    header
                    sectionPicker

                    Group {
                        switch selectedSection {
                        case .calculator:
                            calculatorView
                        case .prices:
                            pricesView
                        case .units:
                            unitsView
                        case .history:
                            historyView
                        }
                    }
                    .animation(.snappy, value: selectedSection)
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .frame(maxWidth: contentMaxWidth)

                if !toastMessage.isEmpty {
                    VStack {
                        Spacer()
                        Text(toastMessage)
                            .font(.footnote.weight(.black))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color(hex: "10231D").opacity(0.94))
                            .clipShape(Capsule())
                            .padding(.bottom, 20)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear(perform: loadTape)
        .onChange(of: tape) { _, newValue in
            saveTape(newValue)
        }
        .dynamicTypeSize(.small ... .large)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("WerkRechner")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "13251F"))
                Text("Profi-Rechner für Büro, Werkstatt und Alltag")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(hex: "5E716A"))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 5) {
                Badge(text: "Offline", systemImage: "lock.shield")
                Badge(text: "Kein Tracking", systemImage: "eye.slash")
            }
        }
    }

    private var sectionPicker: some View {
        HStack(spacing: 8) {
            ForEach(AppSection.allCases, id: \.self) { section in
                Button {
                    selectedSection = section
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: section.icon)
                            .font(.system(size: 14, weight: .bold))
                        Text(section.rawValue)
                            .font(.caption2.weight(.heavy))
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(selectedSection == section ? Color(hex: "10231D") : Color(hex: "657871"))
                    .frame(maxWidth: .infinity, minHeight: 43)
                    .background(selectedSection == section ? Color(hex: "D9F0E3") : .white)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(selectedSection == section ? Color(hex: "7DC39B") : Color(hex: "DDE7E2"), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var calculatorView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 7) {
                calculatorDisplay

                HStack(spacing: 8) {
                    ToolButton(title: angleMode.rawValue) {
                        angleMode = angleMode == .degrees ? .radians : .degrees
                    }
                    ToolIconButton(systemImage: "delete.left", accessibilityLabel: "Letzte Eingabe löschen") { backspace() }
                    ToolIconButton(systemImage: "doc.on.doc", accessibilityLabel: "Ergebnis kopieren") { copyCurrentResult() }
                    ToolButton(title: "AC", emphasis: true) { clearCalculator() }
                }

                memoryStrip

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(scienceRows.flatMap { $0 }, id: \.self) { item in
                        CalculatorButton(title: item, role: .scientific) {
                            tapScientific(item)
                        }
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(keyRows.flatMap { $0 }, id: \.self) { item in
                        CalculatorButton(title: item, role: buttonRole(for: item)) {
                            tapKey(item)
                        }
                    }
                }

                quickStrip
            }
            .padding(.bottom, 24)
        }
    }

    private var calculatorDisplay: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Wissenschaftlich")
                    .font(.caption.weight(.black))
                    .textCase(.uppercase)
                    .foregroundStyle(Color(hex: "60746C"))
                Spacer()
                Text(angleMode.rawValue)
                    .font(.caption.weight(.black))
                    .foregroundStyle(Color(hex: "1E7B55"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                Text(expression.isEmpty ? "0" : localizedExpression(expression))
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "11231D"))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            HStack(alignment: .bottom, spacing: 10) {
                Text(errorText.isEmpty ? "Ergebnis" : errorText)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(errorText.isEmpty ? Color(hex: "60746C") : Color(hex: "B3261E"))
                Spacer()
                Text(displayResult)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "1E7B55"))
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.58)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 112)
        .background(Color(hex: "DDE9E1"))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: "C7D8CE"), lineWidth: 1)
        )
    }

    private var quickStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Schnellzugriff")
                .font(.subheadline.weight(.black))
                .foregroundStyle(Color(hex: "13251F"))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    QuickChip(title: "19% MwSt", subtitle: "Netto/Brutto") { selectedSection = .prices }
                    QuickChip(title: "Skonto", subtitle: "Zahlbetrag") { selectedSection = .prices }
                    QuickChip(title: "Marge", subtitle: "Aufschlag") { selectedSection = .prices }
                    QuickChip(title: "DIN/Metrik", subtitle: "Einheiten") { selectedSection = .units }
                }
            }

            Text("Konstanten")
                .font(.caption.weight(.black))
                .foregroundStyle(Color(hex: "60746C"))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ConstantChip(title: "π", value: Double.pi) { insertConstant("pi", value: Double.pi) }
                    ConstantChip(title: "e", value: M_E) { insertConstant("e", value: M_E) }
                    ConstantChip(title: "φ", value: 1.61803398875) { insertConstant("1.61803398875", value: 1.61803398875) }
                    ConstantChip(title: "MwSt 19", value: 1.19) { insertConstant("1.19", value: 1.19) }
                    ConstantChip(title: "MwSt 7", value: 1.07) { insertConstant("1.07", value: 1.07) }
                }
            }
        }
        .padding(10)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
        )
    }

    private var memoryStrip: some View {
        HStack(spacing: 6) {
            Text("M \(formatGerman(memoryValue, digits: 4))")
                .font(.caption2.weight(.black))
                .foregroundStyle(memoryValue == 0 ? Color(hex: "8A9A94") : Color(hex: "1E7B55"))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                MemoryButton(title: "MC") {
                    memoryValue = 0
                    displayResult = "M gelöscht"
                }
                MemoryButton(title: "MR") {
                    expression = String(memoryValue)
                    displayResult = formatGerman(memoryValue)
                }
                MemoryButton(title: "M+") {
                    guard let value = currentCalculatorValue() else {
                        showInputError("Keine gültige Zahl")
                        return
                    }
                    memoryValue += value
                    displayResult = "M \(formatGerman(memoryValue, digits: 4))"
                }
                MemoryButton(title: "M−") {
                    guard let value = currentCalculatorValue() else {
                        showInputError("Keine gültige Zahl")
                        return
                    }
                    memoryValue -= value
                    displayResult = "M \(formatGerman(memoryValue, digits: 4))"
                }
            }
        }
        .padding(7)
        .background(.white.opacity(0.78))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var pricesView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                PremiumPanel(title: "MwSt: Netto / Brutto", systemImage: "receipt") {
                    Picker("", selection: $vatMode) {
                        ForEach(VatMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("MwSt Eingabeart")

                    HelperText(text: vatMode == .gross ? "Eingabe als Bruttobetrag. Netto und Steuer werden sauber getrennt." : "Eingabe als Nettobetrag. Brutto und Steuer werden berechnet.")
                    MoneyField(title: "Betrag", text: $vatAmountText)
                    if !isGermanNumberInput(vatAmountText) {
                        WarningText(text: "Bitte gültigen Betrag eingeben.")
                    }

                    HStack(spacing: 8) {
                        RateButton(title: "19%", isSelected: vatRate == 19) { vatRate = 19 }
                        RateButton(title: "7%", isSelected: vatRate == 7) { vatRate = 7 }
                    }

                    let values = vatValues
                    ResultLine(title: "Netto", value: "\(formatGerman(values.net, digits: 2)) €")
                    ResultLine(title: "MwSt \(formatGerman(vatRate, digits: 0))%", value: "\(formatGerman(values.tax, digits: 2)) €")
                    ResultLine(title: "Brutto", value: "\(formatGerman(values.gross, digits: 2)) €", prominent: true)
                    PanelActionButton(title: "MwSt im Verlauf speichern", systemImage: "plus.circle") {
                        guard isGermanNumberInput(vatAmountText) else {
                            showInputError("Bitte gültigen Betrag eingeben")
                            return
                        }
                        addTape(expression: "MwSt \(formatGerman(vatRate, digits: 0))% \(vatMode.title): \(vatAmountText) €", result: values.gross)
                        showToast("Im Verlauf gespeichert")
                    }
                }

                PremiumPanel(title: "Skonto & Rabatt", systemImage: "tag") {
                    HelperText(text: "Skonto zeigt den Zahlbetrag nach Abzug. Rabatt zeigt den reduzierten Angebotspreis.")
                    MoneyField(title: "Rechnungsbetrag", text: $invoiceText)
                    MoneyField(title: "Skonto %", text: $skontoText)
                    if !isGermanNumberInput(invoiceText) || !isGermanNumberInput(skontoText) || !isPercentInput(skontoText) {
                        WarningText(text: "Bitte Rechnungsbetrag und Skonto als Zahl eingeben.")
                    }

                    let invoice = parseGerman(invoiceText)
                    let skonto = parseGerman(skontoText)
                    let skontoAmount = invoice * skonto / 100
                    ResultLine(title: "Skonto", value: "\(formatGerman(skontoAmount, digits: 2)) €")
                    ResultLine(title: "Zahlbetrag", value: "\(formatGerman(invoice - skontoAmount, digits: 2)) €", prominent: true)

                    Divider().padding(.vertical, 6)

                    MoneyField(title: "Listenpreis", text: $listPriceText)
                    MoneyField(title: "Rabatt %", text: $discountText)
                    if !isGermanNumberInput(listPriceText) || !isGermanNumberInput(discountText) || !isPercentInput(discountText) {
                        WarningText(text: "Bitte Listenpreis und Rabatt als Zahl eingeben.")
                    }

                    let listPrice = parseGerman(listPriceText)
                    let discount = parseGerman(discountText)
                    let discountAmount = listPrice * discount / 100
                    ResultLine(title: "Rabatt", value: "\(formatGerman(discountAmount, digits: 2)) €")
                    ResultLine(title: "Nach Rabatt", value: "\(formatGerman(listPrice - discountAmount, digits: 2)) €", prominent: true)
                    PanelActionButton(title: "Preis im Verlauf speichern", systemImage: "plus.circle") {
                        guard isGermanNumberInput(invoiceText),
                              isGermanNumberInput(skontoText),
                              isPercentInput(skontoText),
                              isGermanNumberInput(listPriceText),
                              isGermanNumberInput(discountText),
                              isPercentInput(discountText)
                        else {
                            showInputError("Bitte gültige Preiswerte eingeben")
                            return
                        }
                        addTape(expression: "Skonto \(skontoText)% / Rabatt \(discountText)%", result: invoice - skontoAmount)
                        showToast("Im Verlauf gespeichert")
                    }
                }

                PremiumPanel(title: "Marge & Aufschlag", systemImage: "chart.line.uptrend.xyaxis") {
                    HelperText(text: "Marge bezieht sich auf den Verkaufspreis. Aufschlag bezieht sich auf die Kosten.")
                    MoneyField(title: "Kosten", text: $costText)
                    MoneyField(title: "Verkaufspreis", text: $saleText)
                    if !isGermanNumberInput(costText) || !isGermanNumberInput(saleText) {
                        WarningText(text: "Bitte Kosten und Verkaufspreis als Zahl eingeben.")
                    }

                    let cost = parseGerman(costText)
                    let sale = parseGerman(saleText)
                    let margin = sale == 0 ? 0 : (sale - cost) / sale * 100
                    let markup = cost == 0 ? 0 : (sale - cost) / cost * 100

                    ResultLine(title: "Marge", value: "\(formatGerman(margin, digits: 2)) %")
                    ResultLine(title: "Aufschlag", value: "\(formatGerman(markup, digits: 2)) %", prominent: true)
                    PanelActionButton(title: "Marge im Verlauf speichern", systemImage: "plus.circle") {
                        guard isGermanNumberInput(costText),
                              isGermanNumberInput(saleText)
                        else {
                            showInputError("Bitte gültige Margenwerte eingeben")
                            return
                        }
                        addTape(expression: "Marge bei \(saleText) € Verkauf", result: margin)
                        showToast("Im Verlauf gespeichert")
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }

    private var unitsView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                PremiumPanel(title: "DIN / Metrisch", systemImage: "ruler") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
                        unitCategoryButton(unitCategories[0])
                        unitCategoryButton(unitCategories[1])
                        unitCategoryButton(unitCategories[2])
                        unitCategoryButton(unitCategories[3])
                        unitCategoryButton(unitCategories[4])
                        unitCategoryButton(unitCategories[5])
                        unitCategoryButton(unitCategories[6])
                        unitCategoryButton(unitCategories[7])
                    }
                }

                PremiumPanel(title: selectedUnitCategory.title, systemImage: "arrow.left.arrow.right") {
                    MoneyField(title: "Wert", text: $unitValueText)
                    if !isGermanNumberInput(unitValueText) {
                        WarningText(text: "Bitte gültigen Wert eingeben.")
                    }

                    HStack(alignment: .top, spacing: 10) {
                        UnitMenu(title: "Von", selection: $sourceUnit, units: Array(selectedUnitCategory.units.keys).sorted())
                        Image(systemName: "arrow.right")
                            .font(.headline.weight(.black))
                            .foregroundStyle(Color(hex: "60746C"))
                            .padding(.top, 32)
                        UnitMenu(title: "Nach", selection: $targetUnit, units: Array(selectedUnitCategory.units.keys).sorted())
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(formatGerman(parseGerman(unitValueText))) \(sourceUnit)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color(hex: "60746C"))
                        Text("\(formatGerman(convertedUnitValue)) \(targetUnit)")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: "10231D"))
                            .minimumScaleFactor(0.65)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color(hex: "DDE9E1"))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button {
                        guard isGermanNumberInput(unitValueText) else {
                            showInputError("Bitte gültigen Wert eingeben")
                            return
                        }
                        addTape(expression: "\(unitValueText) \(sourceUnit) → \(targetUnit)", result: convertedUnitValue)
                        selectedSection = .history
                    } label: {
                        Label("In Verlauf übernehmen", systemImage: "plus.circle")
                            .font(.headline.weight(.black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Color(hex: "1E7B55"))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 24)
        }
    }

    private func unitCategoryButton(_ category: UnitCategory) -> some View {
        Button {
            selectedUnitCategory = category
            let units = Array(category.units.keys).sorted()
            sourceUnit = units.first ?? ""
            targetUnit = units.dropFirst().first ?? units.first ?? ""
        } label: {
            Text(category.title)
                .font(.subheadline.weight(.black))
                .foregroundStyle(selectedUnitCategory.id == category.id ? Color(hex: "10231D") : Color(hex: "60746C"))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(selectedUnitCategory.id == category.id ? Color(hex: "D9F0E3") : Color(hex: "F5F8F6"))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var historyView: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rechenverlauf")
                        .font(.title2.weight(.black))
                        .foregroundStyle(Color(hex: "13251F"))
                    Text("Berechnungen bleiben lokal auf diesem Gerät.")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(hex: "60746C"))
                }
                Spacer()
                Button {
                    showClearHistoryConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color(hex: "60746C"))
                        .frame(width: 44, height: 44)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Verlauf löschen")
                .disabled(tape.isEmpty)
            }
            .confirmationDialog("Verlauf löschen?", isPresented: $showClearHistoryConfirmation, titleVisibility: .visible) {
                Button("Alle Einträge löschen", role: .destructive) {
                    tape.removeAll()
                    showToast("Verlauf gelöscht")
                }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Diese Aktion entfernt nur lokale Einträge auf diesem Gerät.")
            }

            if tape.isEmpty {
                ContentUnavailableView(
                    "Noch kein Verlauf",
                    systemImage: "clock",
                    description: Text("Rechnungen erscheinen automatisch hier.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        ForEach(tape) { entry in
                            Button {
                                reuseTapeEntry(entry)
                            } label: {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(localizedExpression(entry.expression))
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(Color(hex: "60746C"))
                                            .lineLimit(1)
                                        Text(formatGermanTime(entry.date))
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(Color(hex: "8A9A94"))
                                        Text(formatGermanDate(entry.date))
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(Color(hex: "8A9A94"))
                                    }
                                    Spacer()
                                    Text(formatGerman(entry.result))
                                        .font(.title3.weight(.black))
                                        .foregroundStyle(Color(hex: "10231D"))
                                        .multilineTextAlignment(.trailing)
                                }
                                .padding(14)
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Erneut verwenden") {
                                    reuseTapeEntry(entry)
                                }
                                Button("Ergebnis kopieren") {
                                    copyText(formatGerman(entry.result))
                                }
                                Button("Ausdruck kopieren") {
                                    copyText("\(localizedExpression(entry.expression)) = \(formatGerman(entry.result))")
                                }
                                Button("Eintrag löschen", role: .destructive) {
                                    removeTapeEntry(entry)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private var vatValues: (net: Double, tax: Double, gross: Double) {
        let amount = parseGerman(vatAmountText)
        if vatMode == .gross {
            let net = amount / (1 + vatRate / 100)
            return (net, amount - net, amount)
        }
        let gross = amount * (1 + vatRate / 100)
        return (amount, gross - amount, gross)
    }

    private var convertedUnitValue: Double {
        let value = parseGerman(unitValueText)
        if selectedUnitCategory.kind == .fuelConsumption {
            return convertFuelConsumption(value: value, from: sourceUnit, to: targetUnit)
        }
        guard
            let source = selectedUnitCategory.units[sourceUnit],
            let target = selectedUnitCategory.units[targetUnit],
            target != 0
        else { return 0 }
        return value * source / target
    }

    private func convertFuelConsumption(value: Double, from source: String, to target: String) -> Double {
        guard value != 0 else { return 0 }

        let litersPer100Km: Double
        switch source {
        case "km/l":
            litersPer100Km = 100 / value
        case "mpg":
            litersPer100Km = 235.214583 / value
        default:
            litersPer100Km = value
        }

        switch target {
        case "km/l":
            return 100 / litersPer100Km
        case "mpg":
            return 235.214583 / litersPer100Km
        default:
            return litersPer100Km
        }
    }

    private func tapKey(_ key: String) {
        errorText = ""
        switch key {
        case "=":
            calculate()
        case ",":
            appendDecimalSeparator()
        case "÷":
            appendOperator("/")
        case "×":
            appendOperator("*")
        case "−":
            appendOperator("-")
        case "+":
            appendOperator("+")
        default:
            appendValueToken(key)
        }
    }

    private func tapScientific(_ key: String) {
        errorText = ""
        switch key {
        case "sin", "cos", "tan", "ln", "log":
            appendValueToken("\(key)(")
        case "√":
            appendValueToken("sqrt(")
        case "π":
            appendValueToken("pi")
        case "±":
            if expression.hasPrefix("-") {
                expression.removeFirst()
            } else {
                guard canAppend("-") else { return }
                expression = "-" + expression
            }
        case "(", "^":
            guard canAppend(key) else { return }
            expression += key
        case ")":
            guard canAppend(")") else { return }
            expression += ")"
        case "%":
            if !expression.isEmpty {
                guard canAppend("%") else { return }
                expression += "%"
            }
        default:
            expression += key
        }
    }

    private func calculate() {
        do {
            let value = try ExpressionParser(expression: expression, angleMode: angleMode).parse()
            displayResult = formatGerman(value)
            errorText = ""
            addTape(expression: expression, result: value)
            expression = String(value)
        } catch let error as LocalizedError {
            showInputError(error.errorDescription ?? "Eingabe prüfen")
        } catch {
            showInputError("Eingabe prüfen")
        }
    }

    private func clearCalculator() {
        expression = ""
        displayResult = "Bereit"
        errorText = ""
    }

    private func copyCurrentResult() {
        guard let value = currentCalculatorValue() else {
            showInputError("Keine gültige Zahl")
            return
        }
        copyText(formatGerman(value))
    }

    private func copyText(_ text: String) {
        UIPasteboard.general.string = text
        showToast("Kopiert")
    }

    private func insertConstant(_ token: String, value: Double) {
        appendValueToken(token)
        displayResult = formatGerman(value)
    }

    private func showInputError(_ message: String) {
        errorText = message
        showToast(message)
    }

    private func showToast(_ message: String) {
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            if toastMessage == message {
                toastMessage = ""
            }
        }
    }

    private func currentCalculatorValue() -> Double? {
        if let parsed = try? ExpressionParser(expression: expression, angleMode: angleMode).parse() {
            return parsed
        }
        guard displayResult.rangeOfCharacter(from: .decimalDigits) != nil,
              errorText.isEmpty
        else { return nil }
        let fallback = parseGerman(displayResult)
        return fallback.isFinite ? fallback : nil
    }

    private func backspace() {
        if !expression.isEmpty {
            expression.removeLast()
        }
    }

    private func buttonRole(for key: String) -> CalculatorButton.Role {
        if key == "=" { return .equals }
        if ["÷", "×", "−", "+"].contains(key) { return .operatorKey }
        return .number
    }

    private func appendOperator(_ op: String) {
        guard canAppend(op) else { return }
        if expression.isEmpty {
            if op == "-" {
                expression = "-"
            } else {
                showInputError("Erst Zahl eingeben")
            }
            return
        }

        if let last = expression.last, isOperator(last) {
            expression.removeLast()
        }
        expression += op
    }

    private func appendDecimalSeparator() {
        guard canAppend(".") else { return }
        let currentNumber = expression.split(whereSeparator: { "+-*/^()".contains($0) }).last ?? ""
        guard !currentNumber.contains(".") else { return }

        if expression.isEmpty || expression.last == "(" || expression.last.map({ isOperator($0) }) == true {
            expression += "0"
        }
        expression += "."
    }

    private func appendValueToken(_ token: String) {
        guard canAppend(token) else { return }
        if needsImplicitMultiplication(before: token) {
            guard canAppend(token + "*") else { return }
            expression += "*"
        }
        expression += token
    }

    private func canAppend(_ token: String) -> Bool {
        guard expression.count + token.count <= maxExpressionLength else {
            showInputError("Ausdruck ist zu lang")
            return false
        }
        return true
    }

    private func needsImplicitMultiplication(before token: String) -> Bool {
        guard let last = expression.last,
              let first = token.first
        else { return false }

        let previousIsValue = last.isNumber || last == ")" || last == "%" || last.isLetter
        let nextStartsValue = first.isNumber || first == "(" || first.isLetter
        return previousIsValue && nextStartsValue
    }

    private func isOperator(_ character: Character) -> Bool {
        "+-*/^".contains(character)
    }

    private func addTape(expression: String, result: Double) {
        guard result.isFinite else { return }
        tape.insert(TapeEntry(id: UUID(), expression: expression, result: result, date: Date()), at: 0)
        tape = Array(tape.prefix(50))
    }

    private func isGermanNumberInput(_ text: String) -> Bool {
        parseGermanOptional(text) != nil
    }

    private func isPercentInput(_ text: String) -> Bool {
        guard let value = parseGermanOptional(text) else { return false }
        return (0...100).contains(value)
    }

    private func reuseTapeEntry(_ entry: TapeEntry) {
        expression = String(entry.result)
        displayResult = formatGerman(entry.result)
        errorText = ""
        selectedSection = .calculator
    }

    private func removeTapeEntry(_ entry: TapeEntry) {
        tape.removeAll { $0.id == entry.id }
        showToast("Eintrag gelöscht")
    }

    private func loadTape() {
        guard let data = storedTape.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([TapeEntry].self, from: data)
        else { return }
        tape = decoded
    }

    private func saveTape(_ entries: [TapeEntry]) {
        guard let data = try? JSONEncoder().encode(entries),
              let json = String(data: data, encoding: .utf8)
        else { return }
        storedTape = json
    }
}

enum AngleMode: String {
    case degrees = "DEG"
    case radians = "RAD"
}

enum VatMode: String, CaseIterable {
    case gross
    case net

    var title: String {
        switch self {
        case .gross: "Brutto"
        case .net: "Netto"
        }
    }
}

struct CalculatorButton: View {
    enum Role {
        case number
        case operatorKey
        case equals
        case scientific
    }

    let title: String
    let role: Role
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: role == .scientific ? 15 : 22, weight: .black, design: .rounded))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: role == .scientific ? 36 : 48)
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var background: Color {
        switch role {
        case .number: Color.white
        case .operatorKey: Color(hex: "F5C542")
        case .equals: Color(hex: "1E7B55")
        case .scientific: Color(hex: "234238")
        }
    }

    private var foreground: Color {
        switch role {
        case .equals, .scientific: .white
        default: Color(hex: "10231D")
        }
    }
}

struct MemoryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.black))
                .foregroundStyle(Color(hex: "10231D"))
                .frame(width: 42, height: 28)
                .background(Color(hex: "F5F8F6"))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct ToolButton: View {
    let title: String
    var emphasis = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.black))
                .foregroundStyle(emphasis ? .white : Color(hex: "10231D"))
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(emphasis ? Color(hex: "B84A3A") : .white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct ToolIconButton: View {
    let systemImage: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline.weight(.black))
                .foregroundStyle(Color(hex: "10231D"))
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct PremiumPanel<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(title, systemImage: systemImage)
                    .font(.headline.weight(.black))
                    .foregroundStyle(Color(hex: "13251F"))
                Spacer()
            }
            content
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 14, y: 8)
    }
}

struct Badge: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption2.weight(.black))
            .foregroundStyle(Color(hex: "1E7B55"))
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Color(hex: "E4F2EA"))
            .clipShape(Capsule())
    }
}

struct MoneyField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.black))
                .foregroundStyle(Color(hex: "60746C"))
            TextField(title, text: $text)
                .keyboardType(.decimalPad)
                .font(.title3.weight(.black))
                .foregroundStyle(Color(hex: "10231D"))
                .padding(.horizontal, 12)
                .frame(minHeight: 50)
                .background(Color(hex: "F5F8F6"))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
                )
        }
    }
}

struct HelperText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color(hex: "60746C"))
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct WarningText: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.caption.weight(.bold))
            .foregroundStyle(Color(hex: "B3261E"))
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct ResultLine: View {
    let title: String
    let value: String
    var prominent = false

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(prominent ? Color(hex: "10231D") : Color(hex: "60746C"))
            Spacer()
            Text(value)
                .font((prominent ? Font.title3 : Font.body).weight(.black))
                .foregroundStyle(prominent ? Color(hex: "1E7B55") : Color(hex: "10231D"))
                .multilineTextAlignment(.trailing)
        }
        .padding(prominent ? 12 : 0)
        .background(prominent ? Color(hex: "EEF6F1") : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct RateButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.black))
                .foregroundStyle(Color(hex: "10231D"))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Color(hex: "F5C542") : Color(hex: "F5F8F6"))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(isSelected ? Color(hex: "D6A91E") : Color(hex: "DDE7E2"), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct PanelActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.black))
                .foregroundStyle(Color(hex: "1E7B55"))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(Color(hex: "EAF5EF"))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(hex: "B9D8C6"), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct UnitMenu: View {
    let title: String
    @Binding var selection: String
    let units: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.black))
                .foregroundStyle(Color(hex: "60746C"))
            Menu {
                ForEach(units, id: \.self) { unit in
                    Button(unit) {
                        selection = unit
                    }
                }
            } label: {
                HStack {
                    Text(selection)
                        .font(.headline.weight(.black))
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.black))
                }
                .foregroundStyle(Color(hex: "10231D"))
                .padding(.horizontal, 12)
                .frame(minHeight: 50)
                .background(Color(hex: "F5F8F6"))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(hex: "DDE7E2"), lineWidth: 1)
                )
            }
        }
    }
}

struct ConstantChip: View {
    let title: String
    let value: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(Color(hex: "10231D"))
                Text(formatGerman(value, digits: 5))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(hex: "60746C"))
                    .lineLimit(1)
            }
            .frame(width: 96, height: 46, alignment: .leading)
            .padding(.horizontal, 10)
            .background(Color(hex: "F5F8F6"))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct QuickChip: View {
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption.weight(.black))
                    .foregroundStyle(Color(hex: "10231D"))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(hex: "60746C"))
                    .lineLimit(1)
            }
            .frame(width: 112, height: 46, alignment: .leading)
            .padding(.horizontal, 10)
            .background(Color(hex: "F5F8F6"))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

enum ExpressionError: LocalizedError {
    case empty
    case invalid
    case missingClosingParenthesis
    case divisionByZero
    case undefined

    var errorDescription: String? {
        switch self {
        case .empty:
            "Bitte Zahl oder Ausdruck eingeben"
        case .invalid:
            "Eingabe prüfen"
        case .missingClosingParenthesis:
            "Klammer schließen"
        case .divisionByZero:
            "Division durch 0"
        case .undefined:
            "Nicht definiert"
        }
    }
}

final class ExpressionParser {
    private let input: [Character]
    private var index = 0
    private let angleMode: AngleMode

    init(expression: String, angleMode: AngleMode) {
        self.input = Array(expression.replacingOccurrences(of: ",", with: ".").filter { !$0.isWhitespace })
        self.angleMode = angleMode
    }

    func parse() throws -> Double {
        guard !input.isEmpty else { throw ExpressionError.empty }
        let value = try parseExpression()
        guard index == input.count else { throw ExpressionError.invalid }
        guard value.isFinite else { throw ExpressionError.undefined }
        return value
    }

    private func parseExpression() throws -> Double {
        var value = try parseTerm()
        while match("+") || match("-") {
            let op = input[index - 1]
            let rhs = try parseTerm()
            value = op == "+" ? value + rhs : value - rhs
        }
        return value
    }

    private func parseTerm() throws -> Double {
        var value = try parsePower()
        while true {
            if match("*") || match("/") {
                let op = input[index - 1]
                let rhs = try parsePower()
                if op == "/" {
                    guard abs(rhs) > 1e-12 else { throw ExpressionError.divisionByZero }
                    value /= rhs
                } else {
                    value *= rhs
                }
            } else if startsImplicitFactor {
                value *= try parsePower()
            } else {
                break
            }
        }
        return value
    }

    private func parsePower() throws -> Double {
        var value = try parseFactor()
        while match("^") {
            let rhs = try parseFactor()
            value = pow(value, rhs)
            guard value.isFinite else { throw ExpressionError.undefined }
        }
        return value
    }

    private func parseFactor() throws -> Double {
        if match("+") { return try parseFactor() }
        if match("-") { return try -parseFactor() }

        if match("(") {
            let value = try parseExpression()
            guard match(")") else { throw ExpressionError.missingClosingParenthesis }
            return try percentIfNeeded(value)
        }

        if let number = parseNumber() {
            return try percentIfNeeded(number)
        }

        if let identifier = parseIdentifier() {
            if identifier == "pi" { return Double.pi }
            if identifier == "e" { return M_E }
            guard match("(") else { throw ExpressionError.invalid }
            let argument = try parseExpression()
            guard match(")") else { throw ExpressionError.missingClosingParenthesis }
            return try percentIfNeeded(apply(function: identifier, to: argument))
        }

        throw ExpressionError.invalid
    }

    private func parseNumber() -> Double? {
        let start = index
        var hasDigit = false
        while index < input.count, input[index].isNumber || input[index] == "." {
            if input[index].isNumber { hasDigit = true }
            index += 1
        }
        guard hasDigit else {
            index = start
            return nil
        }
        return Double(String(input[start..<index]))
    }

    private func parseIdentifier() -> String? {
        let start = index
        while index < input.count, input[index].isLetter {
            index += 1
        }
        guard start != index else { return nil }
        return String(input[start..<index])
    }

    private func percentIfNeeded(_ value: Double) throws -> Double {
        if match("%") { return value / 100 }
        return value
    }

    private func apply(function: String, to value: Double) throws -> Double {
        let angle = angleMode == .degrees ? value * .pi / 180 : value
        switch function {
        case "sin": return sin(angle)
        case "cos": return cos(angle)
        case "tan":
            guard abs(cos(angle)) > 1e-12 else { throw ExpressionError.undefined }
            return tan(angle)
        case "sqrt":
            guard value >= 0 else { throw ExpressionError.undefined }
            return sqrt(value)
        case "ln":
            guard value > 0 else { throw ExpressionError.undefined }
            return log(value)
        case "log":
            guard value > 0 else { throw ExpressionError.undefined }
            return log10(value)
        default: throw ExpressionError.invalid
        }
    }

    private var startsImplicitFactor: Bool {
        guard index < input.count else { return false }
        let character = input[index]
        return character.isNumber || character.isLetter || character == "." || character == "("
    }

    private func match(_ character: Character) -> Bool {
        guard index < input.count, input[index] == character else { return false }
        index += 1
        return true
    }
}

func parseGerman(_ text: String) -> Double {
    parseGermanOptional(text) ?? 0
}

func parseGermanOptional(_ text: String) -> Double? {
    let trimmed = text
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: "€", with: "")
        .replacingOccurrences(of: "%", with: "")
        .replacingOccurrences(of: " ", with: "")
    guard trimmed.rangeOfCharacter(from: .decimalDigits) != nil else { return nil }

    let normalized = trimmed
        .replacingOccurrences(of: ".", with: "")
        .replacingOccurrences(of: ",", with: ".")
    guard normalized.allSatisfy({ "0123456789.-".contains($0) }),
          normalized.filter({ $0 == "-" }).count <= 1,
          !normalized.dropFirst().contains("-"),
          normalized.filter({ $0 == "." }).count <= 1
    else { return nil }

    return Double(normalized)
}

func formatGerman(_ value: Double, digits: Int = 8) -> String {
    guard value.isFinite else { return "Nicht definiert" }
    let formatter = NumberFormatter()
    formatter.locale = Locale(identifier: "de_DE")
    formatter.numberStyle = .decimal
    formatter.minimumFractionDigits = 0
    formatter.maximumFractionDigits = digits
    return formatter.string(from: NSNumber(value: value)) ?? "0"
}

func formatGermanDate(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "de_DE")
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return formatter.string(from: date)
}

func formatGermanTime(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "de_DE")
    formatter.dateStyle = .none
    formatter.timeStyle = .short
    return formatter.string(from: date)
}

func localizedExpression(_ expression: String) -> String {
    expression
        .replacingOccurrences(of: "*", with: "×")
        .replacingOccurrences(of: "/", with: "÷")
        .replacingOccurrences(of: "-", with: "−")
        .replacingOccurrences(of: ".", with: ",")
        .replacingOccurrences(of: "sqrt", with: "√")
        .replacingOccurrences(of: "pi", with: "π")
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var value: UInt64 = 0
        scanner.scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

#Preview {
    ContentView()
}
