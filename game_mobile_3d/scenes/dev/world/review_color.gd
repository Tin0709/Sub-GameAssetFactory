extends RefCounted
## Display conversion for native Godot review stills. On Mobile the HDR2D
## viewport stores linear RGB(A)16F. Quantising to 8 bits before transfer
## discards the darkest blue and green steps in the trees and street.
static var transfer=PackedByteArray()

static func init_transfer():
	if not transfer.is_empty():return
	var entries=PackedByteArray()
	entries.resize(65536)
	var packed=PackedByteArray([0,0])
	for i in 0x7c01:
		packed.encode_u16(0,i)
		var v=clampf(packed.decode_half(0),0.,1.)
		entries[i]=roundi(255.*Color(v,0.,0.).linear_to_srgb().r)
	transfer=entries

static func display(im:Image,hdr:bool)->Image:
	if not hdr:return im
	if im.get_format()==Image.FORMAT_RGBH:im.convert(Image.FORMAT_RGBAH)
	if im.get_format()==Image.FORMAT_RGBAH:
		init_transfer()
		var src:=im.get_data().to_int64_array()
		var dst=PackedInt32Array()
		dst.resize(src.size())
		var table:PackedByteArray=transfer
		for i in src.size():
			var px:=src[i]
			dst[i]=(-16777216 | table[px&65535] | (table[(px>>16)&65535]<<8) | (table[(px>>32)&65535]<<16))
		return Image.create_from_data(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8,dst.to_byte_array())
	im.convert(Image.FORMAT_RGB8)
	im.linear_to_srgb()
	return im

static func capture(vp:Viewport):
	return display(vp.get_texture().get_image(),vp.use_hdr_2d)
