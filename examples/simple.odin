/*
H a r f b u z z  b i n d i n g s  - An Odin package with bindings to Harfbuzz.

simple.odin - A port to Odin of the simple shaping example shown in HarfBuss API page.

The HarfBuzz API itself is copyright of HarfBuzz copyright holders
Copyright for Odin port (c) 2024, Maurizio M. Gavioli and contributors

LICENSING ("2-Clause BSD License a.k.a. Simplified BSD License a.k.a. FreeBSD License")

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

1) Redistributions of source code must retain the above copyright notice,
   this list of conditions and the following disclaimer.
2) Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

(c) 2024, Maurizio M. Gavioli and contributors
author: Maurizio M. Gavioli, 2024-07-24

HARFBUZZ LICENSE

HarfBuzz itself is licensed under the so-called "Old MIT" license.
For up-to-date details, see https://github.com/harfbuzz/harfbuzz?tab=License-1-ov-file

From:	https://harfbuzz.github.io/a-simple-shaping-example.html
*/

package harfbuzz_simple

import			"core:c"
import			"core:fmt"
import			"core:os"
import			"core:strings"
import hb		"../harfbuzz"
import hb_ot	"../harfbuzz/ot"

// some constants
@private ERROR_ARG:		int		: 1
@private USAGE_TXT:		string	: "Usage:   simple <text_to_shape> <font_file>\nExample: simple \"Hello World!\" \"<font_path>/LiberationSans-Regular.ttf\""

main :: proc()
{
	if len(os.args) < 3
	{
		usage()
		os.exit(ERROR_ARG)
	}
	fmt.printfln("HarfBuzz version: %s\n", hb.version_string())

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
		fmt.printfln("'%c' - ID: %4X; advance: (%d, %d); @ (%5d, %5d)", text[i], glyphid, x_advance, y_advance, cursor_x, cursor_y)
		cursor_x += x_advance;
		cursor_y += y_advance;
	}

	// added to simple shaping example to link the harfbuzz/ot package in
	num_entries:	c.uint
	names:			[^]hb_ot.name_entry_t	= hb_ot.name_list_names(face, &num_entries)
//	free(names)		NO! The returned array is managed by HarrBuzz itself
	fmt.printfln("\n%d names found:", num_entries)
	for i :c.uint = 0; i < num_entries; i += 1
	{
		fmt.printfln("  ID: %4d, lang: %s", names[i].name_id, names[i].language)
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
