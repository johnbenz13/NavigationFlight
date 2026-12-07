import Foundation
import ImageIO
import CoreGraphics
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let source = CGImageSourceCreateWithURL(url as CFURL, nil)!
let im = CGImageSourceCreateImageAtIndex(source, 0, nil)!
print(im.width, im.height, im.alphaInfo.rawValue)
let w=im.width,h=im.height
var bytes=[UInt8](repeating:0,count:w*h*4)
bytes.withUnsafeMutableBytes { buf in
 let ctx=CGContext(data:buf.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
 ctx.draw(im,in:CGRect(x:0,y:0,width:w,height:h))
}
var colors: [String:Int] = [:]
let x0=Int(CommandLine.arguments[2])!, y0=Int(CommandLine.arguments[3])!, x1=Int(CommandLine.arguments[4])!, y1=Int(CommandLine.arguments[5])!
for y in y0..<y1 { for x in x0..<x1 { let i=(y*w+x)*4; let s="\(bytes[i]),\(bytes[i+1]),\(bytes[i+2]),\(bytes[i+3])"; colors[s,default:0]+=1 } }
print(colors.sorted{$0.value>$1.value}.prefix(12))
