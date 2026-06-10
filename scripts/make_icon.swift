// Gera o ícone do Caderno (caderninho âmbar) em 1024px; tamanhos menores via sips.
import AppKit

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else { exit(1) }

func color(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

// Fundo: papel quente com cantos arredondados (estilo macOS).
let bgRect = CGRect(x: 60, y: 60, width: size - 120, height: size - 120)
let bgPath = CGPath(roundedRect: bgRect, cornerWidth: 180, cornerHeight: 180, transform: nil)
ctx.addPath(bgPath)
ctx.setFillColor(color(0xF5F0E8))
ctx.fillPath()

// Capa do caderno em âmbar.
let bookRect = CGRect(x: 250, y: 200, width: 524, height: 624)
let bookPath = CGPath(roundedRect: bookRect, cornerWidth: 48, cornerHeight: 48, transform: nil)
ctx.addPath(bookPath)
ctx.setFillColor(color(0xC9A87C))
ctx.fillPath()

// Lombada mais escura.
let spineRect = CGRect(x: 250, y: 200, width: 90, height: 624)
let spinePath = CGPath(roundedRect: spineRect, cornerWidth: 45, cornerHeight: 45, transform: nil)
ctx.addPath(spinePath)
ctx.setFillColor(color(0xA8865C))
ctx.fillPath()

// Linhas de "texto" na capa.
ctx.setFillColor(color(0xF5F0E8))
for (index, width) in [280.0, 220.0, 250.0].enumerated() {
    let lineRect = CGRect(x: 400, y: 660 - CGFloat(index) * 90, width: width, height: 28)
    let linePath = CGPath(roundedRect: lineRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
    ctx.addPath(linePath)
    ctx.fillPath()
}

// Marcador de página.
ctx.setFillColor(color(0xB07D8C))
ctx.move(to: CGPoint(x: 640, y: 824))
ctx.addLine(to: CGPoint(x: 700, y: 824))
ctx.addLine(to: CGPoint(x: 700, y: 700))
ctx.addLine(to: CGPoint(x: 670, y: 740))
ctx.addLine(to: CGPoint(x: 640, y: 700))
ctx.closePath()
ctx.fillPath()

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
