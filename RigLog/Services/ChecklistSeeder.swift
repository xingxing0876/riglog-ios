import Foundation
import SwiftData

enum ChecklistSeeder {
    struct Template: Sendable {
        let title: String
        let iconName: String
        let subtitle: String
        let items: [String]
    }

    static let templates: [Template] = [
        Template(
            title: "Pre-Trip Safety",
            iconName: "checkmark.shield.fill",
            subtitle: "Walk the rig before you pull out of the site or driveway.",
            items: [
                "Tire pressure & lug torque",
                "Hitch/coupler & breakaway cable",
                "Exterior lights & turn signals",
                "Roof vents & antennas down",
                "Cabinets & fridge latched",
                "Disconnect shore power/water/sewer",
                "Steps & stabilizers retracted",
                "Check propane valves"
            ]
        ),
        Template(
            title: "Camp Setup",
            iconName: "tent.fill",
            subtitle: "Level, hook up, and make camp without skipping a utility.",
            items: [
                "Level RV side-to-side & front-to-back",
                "Chock wheels & deploy stabilizers",
                "Connect surge protector & shore power",
                "Connect water pressure regulator & hose",
                "Connect sewer hose & support",
                "Turn on propane & water heater",
                "Check slideout clearance before extending"
            ]
        ),
        Template(
            title: "Departure & Pack-Up",
            iconName: "arrow.right.circle.fill",
            subtitle: "Dump, disconnect, and do a final walkaround.",
            items: [
                "Dump black then grey tank & rinse",
                "Retract awning & slideouts",
                "Turn off water heater & water pump",
                "Disconnect hoses & power cord",
                "Retract jacks & unchock wheels",
                "Final 360° walkaround"
            ]
        ),
        Template(
            title: "Winterization",
            iconName: "snowflake",
            subtitle: "Protect plumbing, batteries, roof, and tires for storage.",
            items: [
                "Drain fresh water tank & low-point drains",
                "Bypass & drain water heater + pull anode rod",
                "Pump RV antifreeze through hot/cold lines & toilet/shower",
                "Pour antifreeze in P-traps",
                "Disconnect or tender batteries",
                "Inspect roof seals & cover vents/tires"
            ]
        )
    ]

    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<TripChecklist>())) ?? []
        guard existing.isEmpty else { return }

        for (index, template) in templates.enumerated() {
            let checklist = TripChecklist(
                title: template.title,
                iconName: template.iconName,
                subtitle: template.subtitle,
                sortOrder: index
            )
            context.insert(checklist)
            for (itemIndex, title) in template.items.enumerated() {
                let item = ChecklistItem(
                    title: title,
                    isChecked: false,
                    sortOrder: itemIndex,
                    checklist: checklist
                )
                context.insert(item)
            }
        }

        do {
            try context.save()
        } catch {
            assertionFailure("Checklist seed failed: \(error)")
        }
    }
}
