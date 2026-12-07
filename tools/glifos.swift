// dibuja cada texto japonés en escala de grises con la fuente del Mac
// entrada: fuente <tab> tamaño <tab> base <tab> alto <tab> ancho máximo <tab> clave <tab> texto
// (si no entra en el ancho máximo achica la letra)
import Foundation
import CoreText
import CoreGraphics

let entrada = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
for linea in entrada.split(separator: "\n") {
  let p = linea.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
  var tam = Double(p[1])!
  let H = Int(p[3])!, maxW = Double(p[4])!
  var ctline: CTLine
  var ancho: Double
  repeat {
    let font = CTFontCreateWithName(p[0] as CFString, CGFloat(tam), nil)
    let attrs = [kCTFontAttributeName: font, kCTForegroundColorFromContextAttributeName: kCFBooleanTrue!] as CFDictionary
    ctline = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, p[6] as CFString, attrs)!)
    ancho = CTLineGetTypographicBounds(ctline, nil, nil, nil)
    tam -= 0.5
  } while ancho > maxW && tam > 6
  let W = max(1, Int(ceil(ancho)))
  var buf = [UInt8](repeating: 0, count: W * H)
  let ctx = CGContext(data: &buf, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
  ctx.setShouldAntialias(true)
  ctx.setShouldSmoothFonts(false)
  ctx.setFillColor(gray: 1, alpha: 1)
  ctx.textPosition = CGPoint(x: 0, y: CGFloat(Double(p[2])!))
  CTLineDraw(ctline, ctx)
  print("\(p[5])\t\(H)\t\(W)\t" + buf.map { String(format: "%02x", $0) }.joined())
}
