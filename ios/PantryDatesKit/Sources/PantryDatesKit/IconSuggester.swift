// Copyright Justin Bishop, 2026

import FoundationModels

// Suggests the icon that best shows a food, by its name in `FoodIcon`.
public protocol IconSuggester: Sendable {
  // The icon's name, or nil to leave the icon as it is.
  func suggestSymbol(for foodName: String) async -> String?
}

// Asks Apple's on-device Foundation Model, which needs Apple Intelligence. Food names never leave
// the device for it.
public struct OnDeviceIconSuggester: IconSuggester {
  @Generable
  struct IconSuggestion {
    @Guide(description: "Best single icon for the food.")
    var icon: FoodIcon
  }

  private let model = SystemLanguageModel.default
  // The likeliest answer every time.
  private let options = GenerationOptions(samplingMode: .greedy, temperature: 0)
  private let log = FailureLog()

  public init() {}

  public func suggestSymbol(for foodName: String) async -> String? {
    guard model.isAvailable else { return nil }
    let session = LanguageModelSession(
      model: model,
      instructions: """
        You are a food icon classifier. Pick the single best icon for the food.
        Focus on the food itself, not packaging or brand.
        """
    )
    do {
      let response = try await session.respond(
        to: iconPrompt(for: foodName),
        generating: IconSuggestion.self,
        options: options
      )
      return response.content.icon.rawValue
    } catch {
      // Only the log, since the model declines some names every time.
      log.report(.suggestIcon, error)
      return nil
    }
  }

  private func iconPrompt(for foodName: String) -> String {
    """
    Pick the best icon for the food item.
    Food: \(foodName)

    Glossary:
    - amphora = cheese, yogurt, fermented dairy
    - bowl = cereal, oatmeal, granola, grain bowls
    - chocolate = chocolate bars, cocoa, chocolate items
    - energy-bar = protein bars, energy bars, snack bars
    - jar = honey, jam, nut butter, preserves
    - pineapple = pineapple, tropical fruits
    - torus = bagels, donuts, ring-shaped foods
    - hand-platter = condiments, sauces, dips
    - barrel = spices, seasonings, dry powders
    - utensils = unknown or generic food
    - utensils-crossed = shared meal, general cooking
    - chef-hat = prepared dish, chef-made meal
    - cooking-pot = stew, soup, cooked dish
    - microwave = frozen or microwave meal
    - refrigerator = refrigerated or chilled item
    - cup-soda = soda, juice, soft drink
    - glass-water = water or plain beverage
    - drumstick = poultry
    - leafy-green = leafy vegetables
    - shell = shellfish

    Examples:
    Food: Greek yogurt -> icon: amphora
    Food: Everything bagel -> icon: torus
    Food: BBQ sauce -> icon: hand-platter
    Food: Taco seasoning -> icon: barrel
    Food: Cheerios -> icon: bowl
    Food: Dark chocolate -> icon: chocolate
    Food: Clif Bar -> icon: energy-bar
    Food: Strawberry jam -> icon: jar
    Food: Canned pineapple -> icon: pineapple
    """
  }
}

// Suggests a glass of milk for every food, for UI tests, which can't count on Apple Intelligence.
struct SampleIconSuggester: IconSuggester {
  func suggestSymbol(for foodName: String) async -> String? { FoodIcon.milk.rawValue }
}
