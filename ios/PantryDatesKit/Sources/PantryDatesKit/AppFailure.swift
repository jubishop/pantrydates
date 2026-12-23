// Copyright Justin Bishop, 2026

import Foundation

// What the app was doing when an error stopped it, as its log and its reports name it.
public enum AppFailure: String, CaseIterable, Sendable {
  case launch = "LaunchFailure"
  case observeItems = "ObserveItemsFailure"
  case observeFinishedItems = "ObserveFinishedItemsFailure"
  case loadNames = "LoadNamesFailure"
  case addItem = "AddItemFailure"
  case saveItem = "SaveItemFailure"
  case saveIcon = "SaveIconFailure"
  case suggestIcon = "SuggestIconFailure"
  case flagItem = "FlagItemFailure"
  case finishItem = "FinishItemFailure"
  case deleteItem = "DeleteItemFailure"
  case deleteFinishedItem = "DeleteFinishedItemFailure"
  case addDate = "AddDateFailure"
  case deleteDate = "DeleteDateFailure"
  case export = "ExportFailure"

  // The error's domain and code. Its description could quote the food it was about, as a database
  // error's can, so nothing logs or reports that.
  static func detail(_ error: any Error) -> String {
    let error = error as NSError
    return "\(error.domain) \(error.code)"
  }
}

public protocol FailureReporter: Sendable {
  func report(_ failure: AppFailure, _ error: any Error)
}
