# Convierte un dibujo escrito como texto en una textura: un carácter = un píxel.
# "." y los espacios son transparentes. Así las figuras pesan bytes y se editan a mano.
# Quien la dibuje debe usar texture_filter = TEXTURE_FILTER_NEAREST.

static func texture(rows: Array, palette: Dictionary) -> ImageTexture:
	var width = 0
	for row in rows:
		width = max(width, row.length())
	var image = Image.create(width, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key = rows[y][x]
			if key != "." and key != " ":
				assert(palette.has(key), "PixelArt: falta el color '%s'" % key)
				image.set_pixel(x, y, palette[key])
	return ImageTexture.create_from_image(image)
