// from https://harfbuzz.github.io/a-simple-shaping-example.html

package harfbuzz_simple

import "core:c"
import "core:fmt"
import "core:os"
import "core:strings"
import hb "../harfbuzz"

// some constants
@private ERROR_ARG:		int		: 1
@private USAGE_TXT:		string	: "Usage: simple <text_to_shape> <font_file>"

main :: proc()
{
	if len(os.args) < 3
	{
		usage()
		os.exit(ERROR_ARG)
	}
/*	text:		cstring	= strings.clone_to_cstring(os.args[1])
	font_fname:	cstring	= strings.clone_to_cstring(os.args[2])
	defer delete(text)
	defer delete(font_fname)*/
	text:		[^]u8	= raw_data(os.args[1])
	font_fname:	[^]u8	= raw_data(os.args[2])

	// Create a buffer and put your text in it. 

	buf	:= hb.buffer_create();
	hb.buffer_add_utf8(buf, text, -1, 0, -1);

	// Set the script, language and direction of the buffer. 

	// If you know the direction, script, and language
	hb.buffer_set_direction(buf, .DIRECTION_LTR);
	hb.buffer_set_script(buf, .SCRIPT_LATIN);
	hb.buffer_set_language(buf, hb.language_from_string("en", -1));

	// If you don't know the direction, script, and language
	hb.buffer_guess_segment_properties(buf);

	// Create a face and a font from a font file. 
	blob: ^hb.blob_t	= hb.blob_create_from_file(cstring(font_fname)); /* or blob_create_from_file_or_fail() */
	face: ^hb.face_t	= hb.face_create(blob, 0);
	font: ^hb.font_t	= hb.font_create(face);

	// Shape!
	hb.shape(font, buf, nil, 0);

	// Get the glyph and position information. 
	glyph_count:	c.uint;
	glyph_info:		[^]hb.glyph_info_t		= hb.buffer_get_glyph_infos(buf, &glyph_count);
	glyph_pos:		[^]hb.glyph_position_t	= hb.buffer_get_glyph_positions(buf, &glyph_count);

	// Iterate over each glyph. 
	cursor_x: hb.position_t	= 0;
	cursor_y: hb.position_t	= 0;

	for i in 0..<glyph_count
	{
		glyphid:	hb.codepoint_t	= glyph_info[i].codepoint;
		x_offset:	hb.position_t	= glyph_pos[i].x_offset;
		y_offset:	hb.position_t	= glyph_pos[i].y_offset;
		x_advance:	hb.position_t	= glyph_pos[i].x_advance;
		y_advance:	hb.position_t	= glyph_pos[i].y_advance;
		/* draw_glyph(glyphid, cursor_x + x_offset, cursor_y + y_offset); */
		cursor_x += x_advance;
		cursor_y += y_advance;
	}

	// Tidy up. 
	hb.buffer_destroy(buf);
	hb.font_destroy(font);
	hb.face_destroy(face);
	hb.blob_destroy(blob);
}

/*
Displays the syntax help.
*/
usage :: proc()
{
	fmt.println(USAGE_TXT)
}
