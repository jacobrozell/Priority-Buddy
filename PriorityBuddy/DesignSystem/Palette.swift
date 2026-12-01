import SwiftUI

extension Color {
    static let pbBackground = Color("Background")
    static let pbSurface = Color("Surface")
    static let pbSurfaceMuted = Color("SurfaceMuted")
    static let pbTextPrimary = Color("TextPrimary")
    static let pbTextSecondary = Color("TextSecondary")
    static var pbBrand: Color { AppTheme.current.palette.brand.color }
    static var pbBrandSoft: Color { AppTheme.current.palette.brandSoft.color }
    static var pbOnBrand: Color { AppTheme.current.palette.onBrand.color }
    static var pbProductive: Color { AppTheme.current.palette.productive.color }
    static var pbProductiveSoft: Color { AppTheme.current.palette.productiveSoft.color }
}
