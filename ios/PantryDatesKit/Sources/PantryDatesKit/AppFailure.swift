// Copyright Justin Bishop, 2026

import Foundation

// What the app was doing when an error stopped it, as its log and its reports name it.
public enum AppFailure: String, CaseIterable, Sendable {
  case launch = "LaunchFailure"
  case updateDatabase = "UpdateDatabaseFailure"
  case deleteOldCopies = "DeleteOldCopiesFailure"
  case observeItems = "ObserveItemsFailure"
  case observeFinishedItems = "ObserveFinishedItemsFailure"
  case loadFoods = "LoadFoodsFailure"
  case forgetFood = "ForgetFoodFailure"
  case addItem = "AddItemFailure"
  case saveItem = "SaveItemFailure"
  case flagItem = "FlagItemFailure"
  case finishItem = "FinishItemFailure"
  case deleteItem = "DeleteItemFailure"
  case deleteFinishedItem = "DeleteFinishedItemFailure"
  case deleteDate = "DeleteDateFailure"
  case pickDrawing = "PickDrawingFailure"
  case saveDrawing = "SaveDrawingFailure"
  case export = "ExportFailure"
  case readReportChoice = "ReadReportChoiceFailure"
  case saveReportChoice = "SaveReportChoiceFailure"
  case deleteReports = "DeleteReportsFailure"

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
