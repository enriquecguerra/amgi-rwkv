//
//  AccountStoreSwitchFailureTests.swift
//  AppCoreTests
//
//  Created by Vladimir Gusev on 29.08.2026.
//

import Foundation
import Testing
@testable import AppCore

@Suite @MainActor struct AccountStoreSwitchFailureTests {
    @Test func oldProfilesDecodeWithoutNickname() throws {
        let data = Data(#"{"id":"example","displayName":"LongProfile","createdAt":0}"#.utf8)
        let account = try JSONDecoder().decode(AmgiAccount.self, from: data)
        #expect(account.toolbarNickname == nil)
        #expect(account.toolbarName == "LongProfi…")
    }

    @Test func exactLengthUsesFullNameAndLongNamesCanUseNickname() {
        var account = AmgiAccount(id: "example", displayName: "1234567890", createdAt: .now)
        #expect(account.toolbarName == "1234567890")
        account.displayName = "12345678901"
        account.toolbarNickname = "Study"
        #expect(account.toolbarName == "Study")
    }

    @Test func hasSwitchFailureIsFalseWhenNoFailure() {
        let store = AccountStore.shared
        store.switchFailure = nil
        #expect(store.hasSwitchFailure == false)
    }

    @Test func hasSwitchFailureIsTrueWhenFailureSet() {
        let store = AccountStore.shared
        store.switchFailure = "boom"
        #expect(store.hasSwitchFailure == true)
        store.switchFailure = nil
    }

    /// The alert dismisses by writing `false`; that must clear the message so
    /// the alert does not immediately re-present.
    @Test func settingFalseClearsTheFailure() {
        let store = AccountStore.shared
        store.switchFailure = "boom"
        store.hasSwitchFailure = false
        #expect(store.switchFailure == nil)
    }

    /// Writing `true` is meaningless — only the switch itself sets a message —
    /// so it must not fabricate one.
    @Test func settingTrueDoesNotFabricateAMessage() {
        let store = AccountStore.shared
        store.switchFailure = nil
        store.hasSwitchFailure = true
        #expect(store.switchFailure == nil)
    }
}
