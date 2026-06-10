import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \DailyReview.date, order: .reverse) private var reviews: [DailyReview]
    @State private var selectedReview: DailyReview?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Histórico")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)
                Text("Suas revisões diárias passadas")
                    .font(.subheadline)
                    .foregroundStyle(Paper.inkSecondary)

                if reviews.isEmpty {
                    EmptyStateView(icon: "clock.arrow.circlepath",
                                   message: "Nenhuma revisão ainda. Feche seu primeiro dia!")
                } else {
                    // Linha do tempo vertical com pontos.
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(reviews.enumerated()), id: \.element.id) { index, review in
                            HStack(alignment: .top, spacing: 14) {
                                VStack(spacing: 0) {
                                    Circle()
                                        .fill(Paper.accent)
                                        .frame(width: 11, height: 11)
                                    if index < reviews.count - 1 {
                                        Rectangle()
                                            .fill(Paper.line)
                                            .frame(width: 2)
                                            .frame(maxHeight: .infinity)
                                    }
                                }
                                .padding(.top, 16)

                                Button {
                                    selectedReview = review
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(PTBR.longDate(review.date))
                                            .font(.paperHeadline)
                                            .foregroundStyle(Paper.ink)
                                        Text(review.summary)
                                            .font(.callout)
                                            .lineLimit(2)
                                            .foregroundStyle(Paper.inkSecondary)
                                            .multilineTextAlignment(.leading)
                                        HStack(spacing: 12) {
                                            Label("\(review.completedTasks.count) concluídas",
                                                  systemImage: "checkmark.circle")
                                            Label("\(review.capturedItems.count) capturas",
                                                  systemImage: "tray")
                                        }
                                        .font(.caption2)
                                        .foregroundStyle(Paper.inkSecondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .paperCard()
                                }
                                .buttonStyle(.plain)
                                .padding(.bottom, 14)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Histórico")
        .sheet(item: $selectedReview) { review in
            ReviewDetailSheet(review: review)
        }
    }
}

struct ReviewDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let review: DailyReview

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(PTBR.longDate(review.date))
                        .font(.paperTitle2)
                        .foregroundStyle(Paper.ink)
                    ReviewCard(summary: review.summary,
                               completed: review.completedTasks,
                               pending: review.pendingTasks,
                               captured: review.capturedItems,
                               suggestions: review.tomorrowSuggestions)
                }
                .padding(20)
            }
            .background(Paper.background)
            .navigationTitle("Revisão")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 500)
        #endif
    }
}
