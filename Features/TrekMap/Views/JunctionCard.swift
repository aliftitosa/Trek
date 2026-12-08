//
//  JunctionCard.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Heads-up card at the top of the map before a fork: which way to go and how far it is.
struct JunctionCard: View {
    let turn: TurnDirection
    let distance: Double
    let sidePaths: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: turn.systemImage)
                .font(.title2.bold())
                .foregroundStyle(TrekColor.buttonLabel)
                .frame(width: 48, height: 48)
                .background(TrekColor.buttonFill, in: .rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(distance < 15 ? "Junction here" : "Junction in \(TrekFormat.meters(distance))")
                    .font(.caption.bold())
                    .foregroundStyle(TrekColor.textSecondary)
                Text(turn.instruction)
                    .font(.headline)
                Text(sidePaths == 1 ? "1 side path, stay on the trail" : "\(sidePaths) side paths, stay on the trail")
                    .font(.caption)
                    .foregroundStyle(TrekColor.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(TrekColor.card, in: .rect(cornerRadius: 18))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
    }
}