//
//  NowView.swift
//  Anchor
//
//  Default/first tab. Every prompt here is dismissible with zero guilt UI —
//  nothing on this screen tracks whether the user engaged with it.
//

import SwiftUI
import SwiftData

struct NowView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(FeatureSwitch.offKey) private var featuresOffRaw = ""
    @Query(sort: \TrustedContact.sortOrder) private var contacts: [TrustedContact]
    @Query(sort: \GroundingTool.sortOrder) private var groundingTools: [GroundingTool]

    /// Set by ContentView when the daily check-in notification (or its
    /// "Check in now" action) is tapped, so that notification can actually
    /// open the check-in sheet instead of just landing on a blank tab.
    @Binding var openCheckInSignal: Bool

    @State private var showCheckIn = false
    @State private var mascotLine: MascotLine?
    @State private var mascotMood: MascotMood = .neutral

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Anchor.Theme.spacing) {
                    CrisisNumbersView()

                    MascotPresenceView(line: mascotLine, mood: mascotMood)
                        .padding(.top, 4)

                    Button {
                        showCheckIn = true
                    } label: {
                        Label("Check in", systemImage: "circle.hexagongrid.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(Anchor.PrimaryButtonStyle())

                    // Each card below goes with its feature: switched off in Settings > Features, the card is gone (Patch FT1).
                    if !contacts.isEmpty && FeatureSwitch.isOn(.contacts, in: featuresOffRaw) {
                        Anchor.Card {
                            QuickContactsView(contacts: contacts)
                        }
                    }

                    // Only appears once the user has added a Recovery counter.
                    if FeatureSwitch.isOn(.recovery, in: featuresOffRaw) {
                        RecoveryNowCard()
                    }

                    if FeatureSwitch.isOn(.appointments, in: featuresOffRaw) {
                        NextAppointmentCardView()
                    }

                    // Only with the switch on in Settings, and only in the morning.
                    if FeatureSwitch.isOn(.sleep, in: featuresOffRaw) {
                        SleepMorningCard()
                    }

                    if FeatureSwitch.isOn(.safetyPlan, in: featuresOffRaw) {
                        SafetyPlanShortcutView()
                    }

                    if FeatureSwitch.isOn(.decisionPresets, in: featuresOffRaw) {
                        DecisionPresetsQuickView()
                    }

                    if FeatureSwitch.isOn(.grounding, in: featuresOffRaw) {
                        Anchor.Card(accentColor: Anchor.Theme.sage) {
                            GroundingToolsView(allTools: groundingTools)
                        }
                    }

                    if FeatureSwitch.isOn(.tasks, in: featuresOffRaw) {
                        Anchor.Card {
                            TasksNowCard()
                        }
                    }

                    if FeatureSwitch.isOn(.deEscalation, in: featuresOffRaw) {
                        Anchor.Card(accentColor: Anchor.Theme.sage) {
                            DeEscalationCardView()
                        }
                    }

                    if FeatureSwitch.isOn(.affirmations, in: featuresOffRaw) {
                        Anchor.Card {
                            AffirmationsCardView()
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .anchorBackground()
            .navigationTitle("Now")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HelpToolbarButton(topic: .now)
                }
            }
            .sheet(isPresented: $showCheckIn) {
                // The answers to the optional questions are kept on the check-in itself (Patch R5).
                CheckInSliderView()
                .presentationDetents([.large])
                .fullHeightPadSheet()
            }
            .onAppear {
                MascotEngine.seedIfNeeded(context: modelContext)
                let engine = MascotEngine(context: modelContext)
                let newLine = engine.line(for: .appOpen, mood: .neutral)
                mascotLine = newLine
                mascotMood = newLine?.mood ?? .neutral
            }
            .onChange(of: openCheckInSignal) { _, shouldOpen in
                guard shouldOpen else { return }
                showCheckIn = true
                openCheckInSignal = false
            }
        }
    }
}

private extension View {
    /// iPad shows sheets as a short centred card by default, which clips the
    /// check-in sliders. Use the taller page sizing where it exists (iOS 18+).
    @ViewBuilder
    func fullHeightPadSheet() -> some View {
        if #available(iOS 18.0, *) {
            self.presentationSizing(.page)
        } else {
            self
        }
    }
}
