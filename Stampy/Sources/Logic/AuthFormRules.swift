//
//  AuthFormRules.swift
//  Stampy
//
//  Enables the Login and Register buttons. Firebase still rejects a bad password.
//

import Foundation

enum AuthFormRules {
    static func loginIsValid(email: String, password: String) -> Bool {
        !email.isEmpty
            && email.contains("@")
            && !password.isEmpty
            && password.count >= 8
    }

    static func registrationIsValid(
        fullName: String,
        email: String,
        password: String,
        confirmPassword: String
    ) -> Bool {
        !fullName.isEmpty
            && loginIsValid(email: email, password: password)
            && password == confirmPassword
    }
}
