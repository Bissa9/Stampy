import SwiftUI

struct CardDetailsView: View {
    let isProcessing: Bool
    let onPayNow: () -> Void

    @State private var cardNumber = ""
    @State private var cardholderName = ""
    @State private var expiryDate = ""
    @State private var cvv = ""

    var body: some View {
        Form {
            Section("Card information") {
                TextField("Card number", text: $cardNumber)
                    .keyboardType(.numberPad)
                    .onChange(of: cardNumber) { _, newValue in
                        cardNumber = CardEntry.formatNumber(newValue)
                    }

                TextField("Cardholder name", text: $cardholderName)
                    .textInputAutocapitalization(.words)

                HStack {
                    TextField("MM/YY", text: $expiryDate)
                        .keyboardType(.numberPad)
                        .onChange(of: expiryDate) { _, newValue in
                            expiryDate = CardEntry.formatExpiry(newValue)
                        }

                    TextField("CVV", text: $cvv)
                        .keyboardType(.numberPad)
                        .onChange(of: cvv) { _, newValue in
                            cvv = CardEntry.formatCVV(newValue)
                        }
                }
            }

            Section {
                Button {
                    onPayNow()
                } label: {
                    if isProcessing {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Text("Pay now")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .disabled(!isFormValid || isProcessing)
            }
        }
        .navigationTitle("Card details")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var isFormValid: Bool {
        CardEntry.isValid(
            number: cardNumber,
            name: cardholderName,
            expiry: expiryDate,
            cvv: cvv
        )
    }
}

#Preview {
    NavigationStack {
        CardDetailsView(isProcessing: false, onPayNow: {})
    }
}
