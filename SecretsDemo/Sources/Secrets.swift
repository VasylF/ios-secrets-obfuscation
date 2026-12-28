//
//  Secrets.swift
//  SecretsDemo
//
//  Created by Vasyl Fuchenko on 21.12.2026.
//  Copyright © 2026 Elevion Soft. All rights reserved.
//

import Foundation

/// The API key shown on screen.
enum Secrets {
    /// Computed, so the key is de-obfuscated on access and not kept in a static constant.
    static var apiKey: String { AppSecrets.$apiKey }
}
