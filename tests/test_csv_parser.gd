extends GutTest
## CsvParser : lecture d'un texte CSV en table.


func test_reads_header_and_rows() -> void:
	var table := CsvParser.parse("a,b\n1,2\n3,4\n")
	assert_true(table.is_valid(), str(table.errors))
	assert_eq_deep(table.headers, ["a", "b"])
	assert_eq(table.rows.size(), 2)
	assert_eq(table.rows[1]["b"], "4")


func test_records_line_number_of_each_row() -> void:
	var table := CsvParser.parse("a\n\nx\ny\n")
	assert_eq_deep(table.line_numbers, [3, 4])


func test_quoted_field_keeps_its_commas() -> void:
	var table := CsvParser.parse("a,b,c\n1,\"deux, trois\",4\n")
	assert_eq(table.rows[0]["b"], "deux, trois")
	assert_eq(table.rows[0]["c"], "4")


func test_doubled_quote_is_a_literal_quote() -> void:
	var table := CsvParser.parse("a\n\"il dit \"\"non\"\"\"\n")
	assert_eq(table.rows[0]["a"], "il dit \"non\"")


func test_quoted_field_can_span_lines() -> void:
	var table := CsvParser.parse("a,b\n\"ligne 1\nligne 2\",x\ny,z\n")
	assert_eq(table.rows[0]["a"], "ligne 1\nligne 2")
	assert_eq_deep(table.line_numbers, [2, 4])


func test_empty_fields_are_kept() -> void:
	var table := CsvParser.parse("a,b,c\nx,,\n")
	assert_eq_deep(table.rows[0], {"a": "x", "b": "", "c": ""})


func test_crlf_line_endings_and_byte_order_mark_are_handled() -> void:
	var table := CsvParser.parse("﻿a,b\r\n1,2\r\n")
	assert_true(table.is_valid(), str(table.errors))
	assert_eq_deep(table.headers, ["a", "b"])
	assert_eq(table.rows[0]["b"], "2")


func test_last_line_without_newline_is_read() -> void:
	var table := CsvParser.parse("a\nx")
	assert_eq(table.rows.size(), 1)
	assert_eq(table.rows[0]["a"], "x")


func test_row_of_empty_fields_is_ignored() -> void:
	var table := CsvParser.parse("a,b\n1,2\n,\n , \n")
	assert_true(table.is_valid(), str(table.errors))
	assert_eq(table.rows.size(), 1)


func test_spaces_around_quoted_field_are_ignored() -> void:
	var table := CsvParser.parse("a,b\n \"x, y\" ,z\n")
	assert_true(table.is_valid(), str(table.errors))
	assert_eq(table.rows[0]["a"], "x, y")
	assert_eq(table.rows[0]["b"], "z")


func test_quote_after_spaces_following_closing_quote_is_an_error() -> void:
	var table := CsvParser.parse("a\n\"x\" \"y\"\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "ligne 2")


func test_values_are_stripped() -> void:
	var table := CsvParser.parse(" a , b \n 1 , 2 \n")
	assert_eq_deep(table.rows[0], {"a": "1", "b": "2"})


func test_unclosed_quote_is_an_error_with_its_line() -> void:
	var table := CsvParser.parse("a\nx\n\"pas fermé\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "ligne 3")
	assert_string_contains(table.errors[0], "guillemet")


func test_text_after_closing_quote_is_an_error() -> void:
	var table := CsvParser.parse("a\n\"x\"y\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "ligne 2")


func test_wrong_column_count_is_an_error_with_its_line() -> void:
	var table := CsvParser.parse("a,b\n1,2\n3\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "ligne 3 : 1 colonnes au lieu de 2")


func test_duplicate_header_is_an_error() -> void:
	var table := CsvParser.parse("a,a\n1,2\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "« a »")


func test_empty_text_is_an_error() -> void:
	var table := CsvParser.parse("\n\n")
	assert_false(table.is_valid())
	assert_string_contains(table.errors[0], "vide")
