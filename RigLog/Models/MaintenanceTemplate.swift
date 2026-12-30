import Foundation

struct MaintenanceTemplate: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let category: MaintenanceCategory
    let notes: String
    let suggestedIntervalMonths: Int?
    let suggestedIntervalDistanceMiles: Double?
    let prefersDIY: Bool

    static let all: [MaintenanceTemplate] = [
        MaintenanceTemplate(
            id: "roof-seal",
            title: "Roof Seal Inspection",
            category: .roofSeals,
            notes: "Inspect lap sealant, vents, antennas, and front/rear caps. Recaulk any cracked or lifting seals before water intrusion starts.",
            suggestedIntervalMonths: 6,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        ),
        MaintenanceTemplate(
            id: "oil-filter",
            title: "Oil & Filter Change",
            category: .engineChassis,
            notes: "Change engine oil and filter. Record oil spec, filter part number, and any chassis lubrication completed at the same visit.",
            suggestedIntervalMonths: 12,
            suggestedIntervalDistanceMiles: 5000,
            prefersDIY: false
        ),
        MaintenanceTemplate(
            id: "tire-pressure",
            title: "Tire Pressure & Date Code Check",
            category: .tiresBrakes,
            notes: "Set pressures to the sidewall / manufacturer spec when cold. Record DOT date codes and replace tires older than the recommended service life.",
            suggestedIntervalMonths: 1,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        ),
        MaintenanceTemplate(
            id: "winterize",
            title: "Winterize Water Lines",
            category: .winterization,
            notes: "Bypass the water heater, blow out or pump RV antifreeze through the plumbing, and protect the water pump, traps, and exterior shower.",
            suggestedIntervalMonths: 12,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        ),
        MaintenanceTemplate(
            id: "propane-leak",
            title: "Propane Leak Test",
            category: .hvacPropane,
            notes: "Perform a soapy-water or manometer leak test on fittings, regulators, and appliance connections. Confirm detectors are in date.",
            suggestedIntervalMonths: 12,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        ),
        MaintenanceTemplate(
            id: "generator-service",
            title: "Generator Service",
            category: .generator,
            notes: "Change generator oil and filter, inspect the air filter and spark arrestor, and exercise the unit under load. Record generator hours.",
            suggestedIntervalMonths: 12,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: false
        ),
        MaintenanceTemplate(
            id: "wheel-bearing",
            title: "Wheel Bearing Repack",
            category: .tiresBrakes,
            notes: "Remove hubs, inspect races, repack bearings with high-temperature grease, and torque axle nuts to spec. Check brake adjustment.",
            suggestedIntervalMonths: 12,
            suggestedIntervalDistanceMiles: 12000,
            prefersDIY: false
        ),
        MaintenanceTemplate(
            id: "tank-clean",
            title: "Black/Grey Tank Deep Clean",
            category: .plumbingWater,
            notes: "Flush holding tanks, clean sensors, and treat with an enzyme or dedicated tank cleaner. Confirm dump valves seal and operate smoothly.",
            suggestedIntervalMonths: 3,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        ),
        MaintenanceTemplate(
            id: "battery-solar",
            title: "Battery & Solar Check",
            category: .batteriesSolar,
            notes: "Measure resting voltage, clean terminals, check electrolyte on flooded batteries, and confirm solar controller charge profile.",
            suggestedIntervalMonths: 3,
            suggestedIntervalDistanceMiles: nil,
            prefersDIY: true
        )
    ]
}
