// Original Prism icon. MIT, see LICENSE. Build-time only.
import AppKit
let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1024,pixelsHigh:1024,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
func color(_ rgb:Int)->NSColor {
    NSColor(srgbRed:CGFloat(rgb>>16)/255,green:CGFloat((rgb>>8)&255)/255,blue:CGFloat(rgb&255)/255,alpha:1)
}
let tile=NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:188,yRadius:188)
NSGradient(starting:color(0x080b16),ending:color(0x26334b))!.draw(in:tile,angle:65)
tile.lineWidth=4
color(0x485369).setStroke()
tile.stroke()
func facet(_ points:[NSPoint],_ a:Int,_ b:Int){
    let path=NSBezierPath()
    path.move(to:points[0])
    points.dropFirst().forEach{path.line(to:$0)}
    path.close()
    NSGradient(starting:color(a),ending:color(b))!.draw(in:path,angle:55)
}
let tip=NSPoint(x:786,y:656)
facet([NSPoint(x:234,y:240),NSPoint(x:412,y:756),NSPoint(x:688,y:756),tip,NSPoint(x:481,y:560)],0x829abc,0xffffff)
facet([NSPoint(x:234,y:240),NSPoint(x:481,y:560),NSPoint(x:534,y:492)],0x879fca,0xe3f5ff)
facet([NSPoint(x:479,y:414),NSPoint(x:563,y:551),tip,NSPoint(x:674,y:470)],0x008cf4,0x56efff)
NSGraphicsContext.current=nil
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Prism.png"))
