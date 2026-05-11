import SwiftUI

/// Detail view showing the load shedding schedule for a specific area
struct AreaDetailView: View {
    let area: Area

    // FIX (Bug 5b): @EnvironmentObject reads the shared ViewModel from ContentView.
    // The star button here and the swipe action in ScheduleListView now both update
    // the same favouriteIds array — changes are immediately reflected in both views.
    @EnvironmentObject private var viewModel: ScheduleViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                areaHeader

                Divider()

                if viewModel.isLoading {
                    HStack {
                        Spacer()
                        ProgressView("Loading schedule...")
                        Spacer()
                    }
                    .padding(.top, 40)
                } else if let schedule = viewModel.selectedSchedule {
                    scheduleSection(schedule: schedule)
                } else if let error = viewModel.errorMessage {
                    errorSection(message: error)
                }
            }
            .padding()
        }
        .navigationTitle(area.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.toggleFavourite(areaId: area.id)
                } label: {
                    Image(systemName: viewModel.isFavourite(areaId: area.id) ? "star.fill" : "star")
                        .foregroundStyle(viewModel.isFavourite(areaId: area.id) ? .yellow : .gray)
                }
            }
        }
        .onAppear {
            viewModel.loadSchedule(for: area.id)
        }
    }

    // MARK: - Subviews

    private var areaHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text(area.municipality)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(area.province)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack {
                    Text(area.stageDescription)
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Current")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func scheduleSection(schedule: Schedule) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Upcoming Schedule")
                .font(.title3)
                .fontWeight(.semibold)

            if schedule.slots.isEmpty {
                Text("No upcoming load shedding scheduled.")
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            } else {
                ForEach(schedule.slots) { slot in
                    SlotCardView(slot: slot)
                }
            }
        }
    }

    private func errorSection(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title)
                .foregroundStyle(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                viewModel.loadSchedule(for: area.id)
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}

/// Card view for a single time slot
struct SlotCardView: View {
    let slot: TimeSlot

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.displayDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(slot.displayTimeRange)
                    .font(.headline)
                    .monospacedDigit()
            }

            Spacer()

            VStack {
                Text("Stage \(slot.stage)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(stageColor(for: slot.stage).opacity(0.2))
                    .foregroundStyle(stageColor(for: slot.stage))
                    .clipShape(Capsule())

                if slot.isActive {
                    Text("NOW")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(slot.isActive ? Color.red.opacity(0.05) : Color(.systemGray6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(slot.isActive ? Color.red.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }

    private func stageColor(for stage: Int) -> Color {
        switch stage {
        case 1...2: return .yellow
        case 3...4: return .orange
        case 5...6: return .red
        default: return .purple
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AreaDetailView(area: Area(
            id: "preview-1",
            name: "Sandton",
            province: "Gauteng",
            municipality: "City of Johannesburg",
            stage: 4
        ))
        .environmentObject(ScheduleViewModel())
    }
}
