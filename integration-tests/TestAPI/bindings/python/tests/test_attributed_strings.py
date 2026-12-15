import unittest

from fishyjoes_runtime import AttributeContainer, AttributedString, AttributedSubstring, SwiftRange
from fishyjoes_runtime.attribute_container import FoundationAttributes

from testapi import AttributedString_PuttingTypesIntoQuestionablePlaces, AttributedStrings, attributed_strings


class AttributedStringTests(unittest.TestCase):
    @staticmethod
    def make_foundation_attributes(
        language_identifier: str | None = None,
        link: str | None = None,
    ) -> FoundationAttributes:
        result = FoundationAttributes.create_empty()
        result.language_identifier = language_identifier
        result.link = link
        return result

    def test_string_values(self) -> None:
        en = self.make_foundation_attributes(language_identifier="en").as_container()
        pt = self.make_foundation_attributes(language_identifier="pt").as_container()
        ja = self.make_foundation_attributes(language_identifier="ja").as_container()
        zh = self.make_foundation_attributes(language_identifier="zh").as_container()
        ea = self.make_foundation_attributes(link="https://home.unicode.org/emoji").as_container()
        ef = self.make_foundation_attributes(link="https://home.unicode.org/emoji/emoji-frequency").as_container()

        en_attributes = FoundationAttributes.create_from_container(en)
        self.assertEqual(en_attributes.language_identifier, "en")
        self.assertIsNone(en_attributes.link)

        ea_attributes = FoundationAttributes.create_from_container(ea)
        self.assertIsNone(ea_attributes.language_identifier)
        self.assertEqual(ea_attributes.link, "https://home.unicode.org/emoji")

        self.assertEqual(en, self.make_foundation_attributes(language_identifier="en").as_container())
        self.assertNotEqual(en, pt)
        self.assertNotEqual(en, ea)

        enea = AttributeContainer.create_empty()
        enea.merge(en)
        enea.merge(ea)
        enea_attributes = FoundationAttributes.create_from_container(enea)
        self.assertEqual(enea_attributes.language_identifier, "en")
        self.assertEqual(enea_attributes.link, "https://home.unicode.org/emoji")

        self.assertEqual(attributed_strings.get_simple(), AttributedString.create("Hello", attributes=en))
        self.assertEqual(attributed_strings.get_accent(), AttributedString.create("Olá", attributes=pt))
        self.assertEqual(attributed_strings.get_script(), AttributedString.create("こんにちは", attributes=ja))
        self.assertEqual(attributed_strings.get_chinese(), AttributedString.create("你好", attributes=zh))
        self.assertEqual(attributed_strings.get_chinese_bmp(), AttributedString.create("豈更車賈滑", attributes=zh))
        self.assertEqual(attributed_strings.get_chinese_sip(), AttributedString.create("\U00020001\U00020002\U00020003\U00020004", attributes=zh))
        self.assertEqual(attributed_strings.get_emoji(), AttributedString.create("🤯🐶🍓", attributes=ea))
        self.assertEqual(attributed_strings.get_emoji_multi(), AttributedString.create("👨‍👩‍👧‍👦👍🏿🇺🇸", attributes=ef))
        self.assertEqual(attributed_strings.get_polyglot(),attributed_strings.get_simple() + " " + attributed_strings.get_accent() + " " + attributed_strings.get_script())

        self.assertEqual(attributed_strings.get_simple(), attributed_strings.get_simple())
        self.assertNotEqual(attributed_strings.get_simple(), attributed_strings.get_accent())
        self.assertNotEqual(attributed_strings.get_simple(), AttributedString.create(attributed_strings.get_simple().string, attributes=None))

    def test_string_echo(self) -> None:
        self.assertEqual(attributed_strings.echo(attributed_strings.get_simple()), attributed_strings.get_simple())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_accent()), attributed_strings.get_accent())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_chinese()), attributed_strings.get_chinese())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_chinese_bmp()), attributed_strings.get_chinese_bmp())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_chinese_sip()), attributed_strings.get_chinese_sip())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_emoji()), attributed_strings.get_emoji())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_emoji_multi()), attributed_strings.get_emoji_multi())
        self.assertEqual(attributed_strings.echo(attributed_strings.get_polyglot()), attributed_strings.get_polyglot())

    def test_view_iteration_over_indices(self) -> None:
        attributed_string = attributed_strings.get_polyglot() + " " + attributed_strings.get_emoji_multi()

        run_strings: list[str] = []
        run_index = attributed_string.runs.start_index
        while run_index != attributed_string.runs.end_index:
            run_substring = attributed_string.substring_for_range(attributed_string.runs.element_at(run_index).range)
            run_strings.append(run_substring.string)
            run_index = attributed_string.runs.index_after(run_index)
        self.assertEqual(run_strings, ["Hello", " ", "Olá", " ", "こんにちは", " ", "👨‍👩‍👧‍👦👍🏿🇺🇸"])

        run_strings_reversed: list[str] = []
        run_index_reversed = attributed_string.runs.end_index
        while run_index_reversed != attributed_string.runs.start_index:
            run_index_reversed = attributed_string.runs.index_before(run_index_reversed)
            run_substring = attributed_string.substring_for_range(attributed_string.runs.element_at(run_index_reversed).range)
            run_strings_reversed.append(run_substring.string)
        self.assertEqual(run_strings_reversed, ["👨‍👩‍👧‍👦👍🏿🇺🇸", " ", "こんにちは", " ", "Olá", " ", "Hello"])

        character_strings: list[str] = []
        character_index = attributed_string.characters.start_index
        while character_index != attributed_string.characters.end_index:
            character_string = attributed_string.characters.element_at(character_index)
            character_strings.append(character_string)
            character_index = attributed_string.characters.index_after(character_index)
        self.assertEqual(character_strings, [
            "H", "e", "l", "l", "o", " ",
            "O", "l", "á", " ",
            "こ", "ん", "に", "ち", "は", " ",
            "👨‍👩‍👧‍👦", "👍🏿", "🇺🇸"
        ])

        character_strings_reversed: list[str] = []
        character_index_reversed = attributed_string.characters.end_index
        while character_index_reversed != attributed_string.characters.start_index:
            character_index_reversed = attributed_string.characters.index_before(character_index_reversed)
            character_string = attributed_string.characters.element_at(character_index_reversed)
            character_strings_reversed.append(character_string)
        self.assertEqual(character_strings_reversed, [
            "🇺🇸", "👍🏿", "👨‍👩‍👧‍👦",
            " ", "は", "ち", "に", "ん", "こ",
            " ", "á", "l", "O",
            " ", "o", "l", "l", "e", "H",
        ])

        unicode_scalars: list[int] = []
        scalar_index = attributed_string.unicode_scalars.start_index
        while scalar_index != attributed_string.unicode_scalars.end_index:
            character_scalar = attributed_string.unicode_scalars.element_at(scalar_index)
            unicode_scalars.append(character_scalar)
            scalar_index = attributed_string.unicode_scalars.index_after(scalar_index)
        self.assertEqual(unicode_scalars, [
                72, 101, 108, 108, 111, 32,
                79, 108, 225, 32,
                12371, 12435, 12395, 12385, 12399, 32,
                128104, 8205, 128105, 8205, 128103, 8205, 128102, 128077, 127999, 127482, 127480
        ])

        unicode_scalars_reversed: list[int] = []
        scalar_index_reversed = attributed_string.unicode_scalars.end_index
        while scalar_index_reversed != attributed_string.unicode_scalars.start_index:
            scalar_index_reversed = attributed_string.unicode_scalars.index_before(scalar_index_reversed)
            character_scalar = attributed_string.unicode_scalars.element_at(scalar_index_reversed)
            unicode_scalars_reversed.append(character_scalar)
        self.assertEqual(unicode_scalars_reversed, [
            127480, 127482, 127999, 128077, 128102, 8205, 128103, 8205, 128105, 8205, 128104,
            32, 12399, 12385, 12395, 12435, 12371,
            32, 225, 108, 79,
            32, 111, 108, 108, 101, 72,
        ])

    def test_view_iterators(self) -> None:
        attributed_string = attributed_strings.get_polyglot() + " " + attributed_strings.get_emoji_multi()

        self.assertEqual(
            [attributed_string[run.range].string for run in attributed_string.runs],
            ["Hello", " ", "Olá", " ", "こんにちは", " ", "👨‍👩‍👧‍👦👍🏿🇺🇸"]
        )

        self.assertEqual(list(attributed_string.characters), [
            "H", "e", "l", "l", "o", " ",
            "O", "l", "á", " ",
            "こ", "ん", "に", "ち", "は", " ",
            "👨‍👩‍👧‍👦", "👍🏿", "🇺🇸"
        ])

        self.assertEqual(list(attributed_string.unicode_scalars), [
            72, 101, 108, 108, 111, 32,
            79, 108, 225, 32,
            12371, 12435, 12395, 12385, 12399, 32,
            128104, 8205, 128105, 8205, 128103, 8205, 128102, 128077, 127999, 127482, 127480
        ])

    def test_substring(self) -> None:
        attributed_string = attributed_strings.get_polyglot()
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは")

        test_range = SwiftRange(attributed_string.characters.index_after(attributed_string.start_index), attributed_string.characters.index_before(attributed_string.end_index))
        substring = attributed_string.substring_for_range(test_range)
        self.assertEqual(substring.string, "ello Olá こんにち")
        self.assertEqual(substring.base.string, "Hello Olá こんにちは")
        self.assertEqual(substring, substring.substring)

        sub_range = SwiftRange(
            list(substring.runs)[0].range.upper_bound,
            list(substring.runs)[-1].range.lower_bound
        )
        sub_substring = substring[sub_range]
        self.assertEqual(sub_substring.string, " Olá ")
        self.assertEqual(sub_substring.base.string, "Hello Olá こんにちは")

        sub_sub_range = SwiftRange(
            sub_substring.unicode_scalars.index_after(sub_substring.start_index),
            sub_substring.unicode_scalars.index_before(sub_substring.end_index)
        )
        sub_sub_substring = sub_substring[sub_sub_range]
        self.assertEqual(sub_sub_substring.string, "Olá")
        self.assertEqual(sub_sub_substring.base.string, "Hello Olá こんにちは")

        empty_range = SwiftRange(
            sub_sub_substring.end_index,
            sub_sub_substring.end_index
        )
        empty_substring = sub_sub_substring[empty_range]
        self.assertEqual(empty_substring.string, "")
        self.assertEqual(empty_substring.base.string, "Hello Olá こんにちは")
        self.assertEqual(empty_substring, AttributedSubstring.create_empty())

    def test_mutability(self) -> None:
        # Examine an existing attributed string from the test suite
        self.assertEqual(attributed_strings.get_polyglot().string, "Hello Olá こんにちは")
        self.assertEqual(
            [attributed_strings.get_polyglot()[run.range].string for run in attributed_strings.get_polyglot().runs],
            ["Hello", " ", "Olá", " ", "こんにちは"]
        )

        # Attempt to "modify" the attributed string from the test suite, verify only an (unnamed) clone of it changes, but it does not change
        attributed_strings.get_polyglot()[SwiftRange(attributed_strings.get_polyglot().start_index, attributed_strings.get_polyglot().end_index)] = AttributedString.create("H")
        self.assertEqual(attributed_strings.get_polyglot().string, "Hello Olá こんにちは")

        # Name the test suite attributed string in a value, creating a clone of it (Swift-to-Java copies the field, which is declared as a 'let' and is immutable)
        attributed_string = attributed_strings.get_polyglot()
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは")

        # Reference the attributed string, which acts as a reference type like a typical Kotlin object, mirroring changes to the referenced attributed string
        attributed_string_reference = attributed_string
        self.assertEqual(attributed_string_reference.string, "Hello Olá こんにちは")

        # Clone the attributed string, making a copy of its string data and attributes
        attributed_string_clone = attributed_string.clone()
        self.assertEqual(attributed_string_clone.string, "Hello Olá こんにちは")

        # Modify the attributed string's attributes, verify it and the reference change, but the clone and original do not
        test_range = SwiftRange(attributed_string.characters.index_after(attributed_string.start_index), attributed_string.characters.index_before(attributed_string.end_index))
        self.assertEqual(
            [attributed_string[run.range].string for run in attributed_string.runs],
            ["Hello", " ", "Olá", " ", "こんにちは"]
        )
        attributed_string.replace_subrange(test_range, AttributedString.create(attributed_string[test_range].string))
        self.assertEqual(
            [attributed_string[run.range].string for run in attributed_string.runs],
            ["H", "ello Olá こんにち", "は"]
        )
        self.assertEqual(len(list(attributed_string.runs)), 3)
        self.assertEqual(len(list(attributed_string_reference.runs)), 3)
        self.assertEqual(len(list(attributed_string_clone.runs)), 5) # Unchanged
        self.assertEqual(len(list(attributed_strings.get_polyglot().runs)), 5) # Unchanged

        # Modify the attributed string's string data, verify it and the reference change, but the clone and original do not
        attributed_string.replace_subrange(test_range, AttributedString.create("i18n"))
        self.assertEqual(
            [attributed_string[run.range].string for run in attributed_string.runs],
            ["H", "i18n", "は"]
        )
        self.assertEqual(attributed_string.string, "Hi18nは")
        self.assertEqual(attributed_string_reference.string, "Hi18nは")
        self.assertEqual(attributed_string_clone.string, "Hello Olá こんにちは") # Unchanged
        self.assertEqual(attributed_strings.get_polyglot().string, "Hello Olá こんにちは") # Unchanged

        # Modify the clone's string data, verify it changes (merging the first 2 but not last 2 runs), but the attributed string, reference, and original do not
        attributed_string_clone.insert(AttributedString.create("clone", attributes=list(attributed_string_clone.runs)[0].attributes), attributed_string_clone.start_index)
        attributed_string_clone.insert(AttributedString.create("enolc"), attributed_string_clone.end_index)
        self.assertEqual(
            [attributed_string_clone[run.range].string for run in attributed_string_clone.runs],
            ["cloneHello", " ", "Olá", " ", "こんにちは", "enolc"]
        )
        self.assertEqual(attributed_string.string, "Hi18nは") # Unchanged
        self.assertEqual(attributed_string_reference.string, "Hi18nは") # Unchanged
        self.assertEqual(attributed_string_clone.string, "cloneHello Olá こんにちはenolc")
        self.assertEqual(attributed_strings.get_polyglot().string, "Hello Olá こんにちは") # Unchanged

    def test_mutability_variants(self) -> None:
        attributed_string = attributed_strings.get_polyglot()
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは")

        attributed_string.append(AttributedString.create(" "))
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは ")

        attributed_string.append_substring(attributed_string[list(attributed_string.runs)[0].range])
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは Hello")

        es = self.make_foundation_attributes(language_identifier="es").as_container()
        attributed_string.insert(AttributedString.create("Hola", attributes=es), list(attributed_string.runs)[-1].range.lower_bound)
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは HolaHello")

        first_space_range = SwiftRange(
            list(attributed_string.runs)[0].range.upper_bound,
            attributed_string.characters.index_after(list(attributed_string.runs)[0].range.upper_bound)
        )
        attributed_string.insert_substring(attributed_string[first_space_range], list(attributed_string.runs)[-1].range.lower_bound)
        self.assertEqual(attributed_string.string, "Hello Olá こんにちは Hola Hello")

        attributed_string.replace_subrange(list(attributed_string.runs)[0].range, attributed_strings.get_chinese())
        self.assertEqual(attributed_string.string, "你好 Olá こんにちは Hola Hello")

        emoji = attributed_strings.get_emoji_multi()
        flag_range = SwiftRange(emoji.characters.index_before(emoji.end_index), emoji.end_index)
        attributed_string.replace_subrange_with_substring(list(attributed_string.runs)[-1].range, emoji[flag_range])
        self.assertEqual(attributed_string.string, "你好 Olá こんにちは Hola 🇺🇸")

        attributed_string.remove_subrange(list(attributed_string.runs)[0].range)
        self.assertEqual(attributed_string.string, " Olá こんにちは Hola 🇺🇸")

    def test_attribute_merge_replace(self) -> None:
        empty = AttributeContainer.create_empty()
        en = self.make_foundation_attributes(language_identifier="en").as_container()
        pt = self.make_foundation_attributes( language_identifier = "pt" ).as_container()
        ja = self.make_foundation_attributes( language_identifier = "ja" ).as_container()

        attributed_string = attributed_strings.get_polyglot()
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 5)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello", attributes=en).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create(" ", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("Olá", attributes=pt).substring)
        self.assertEqual(attributed_string[run_ranges[3]], AttributedString.create(" ", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[4]], AttributedString.create("こんにちは", attributes=ja).substring)

        attributed_string[run_ranges[1]] = AttributedString.create(attributed_string[run_ranges[1]].string, attributes=attributed_string.runs[run_ranges[0].lower_bound].attributes)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 4)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello ", attributes=en).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create("Olá", attributes=pt).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create(" ", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[3]], AttributedString.create("こんにちは", attributes=ja).substring)

        attributed_string.set_attributes_for_range(run_ranges[2], attributed_string.runs[run_ranges[1].lower_bound].attributes)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 3)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello ", attributes=en).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create("Olá ", attributes=pt).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("こんにちは", attributes=ja).substring)

        mangle_start_index = attributed_string.characters.index_after(attributed_string.start_index)
        mangle_end_index = attributed_string.characters.index_before(attributed_string.end_index)
        mangle_range = SwiftRange(mangle_start_index, mangle_end_index)
        attributed_string.set_attributes_for_range(mangle_range, empty)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 3)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("H", attributes=en).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create("ello Olá こんにち", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("は", attributes=ja).substring)

        link_attribute = self.make_foundation_attributes( link = "https://www.google.com")
        enLink = self.make_foundation_attributes(link="https://www.google.com", language_identifier = "en" ).as_container()
        attributed_string.merge_attributes_for_range(run_ranges[0], link_attribute.as_container())
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 3)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("H", attributes=enLink).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create("ello Olá こんにち", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("は", attributes=ja).substring)

        jaLink = self.make_foundation_attributes(link="https://www.google.com", language_identifier = "ja" ).as_container()
        attributed_string.replace_attributes_for_range(run_ranges[0], en, ja)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 3)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("H", attributes=jaLink).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create("ello Olá こんにち", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("は", attributes=ja).substring)

        attributed_string.set_attributes_for_range(list(attributed_string.runs)[0].range, empty)
        attributed_string.set_attributes_for_range(list(attributed_string.runs)[-1].range, empty)
        self.assertEqual(len(list(attributed_string.runs)), 1)
        self.assertEqual(attributed_string, AttributedString.create("Hello Olá こんにちは", attributes=empty))

    def test_attribute_merge_replace_whole(self) -> None:
        empty = AttributeContainer.create_empty()
        en = self.make_foundation_attributes( language_identifier = "en" ).as_container()
        pt = self.make_foundation_attributes( language_identifier = "pt" ).as_container()
        ja = self.make_foundation_attributes( language_identifier = "ja" ).as_container()

        attributed_string = attributed_strings.get_polyglot()
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 5)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello", attributes=en).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create(" ", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("Olá", attributes=pt).substring)
        self.assertEqual(attributed_string[run_ranges[3]], AttributedString.create(" ", attributes=empty).substring)
        self.assertEqual(attributed_string[run_ranges[4]], AttributedString.create("こんにちは", attributes=ja).substring)

        uri = "http://www.google.com"
        just_link = self.make_foundation_attributes( link = uri ).as_container()
        en_link = self.make_foundation_attributes( language_identifier = "en", link = uri ).as_container()
        pt_link = self.make_foundation_attributes( language_identifier = "pt", link = uri ).as_container()
        ja_link = self.make_foundation_attributes( language_identifier = "ja", link = uri ).as_container()

        attributed_string.merge_attributes(just_link)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 5)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello", attributes=en_link).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create(" ", attributes=just_link).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("Olá", attributes=pt_link).substring)
        self.assertEqual(attributed_string[run_ranges[3]], AttributedString.create(" ", attributes=just_link).substring)
        self.assertEqual(attributed_string[run_ranges[4]], AttributedString.create("こんにちは", attributes=ja_link).substring)

        other_uri = "http://www.bing.com"
        other_link = self.make_foundation_attributes( link = other_uri ).as_container()
        en_other_link = self.make_foundation_attributes( language_identifier = "en", link = other_uri ).as_container()
        pt_other_link = self.make_foundation_attributes( language_identifier = "pt", link = other_uri ).as_container()
        ja_other_link = self.make_foundation_attributes( language_identifier = "ja", link = other_uri ).as_container()

        attributed_string.replace_attributes(just_link, other_link)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 5)
        self.assertEqual(attributed_string[run_ranges[0]], AttributedString.create("Hello", attributes=en_other_link).substring)
        self.assertEqual(attributed_string[run_ranges[1]], AttributedString.create(" ", attributes=other_link).substring)
        self.assertEqual(attributed_string[run_ranges[2]], AttributedString.create("Olá", attributes=pt_other_link).substring)
        self.assertEqual(attributed_string[run_ranges[3]], AttributedString.create(" ", attributes=other_link).substring)
        self.assertEqual(attributed_string[run_ranges[4]], AttributedString.create("こんにちは", attributes=ja_other_link).substring)

        attributed_string.set_attributes(empty)
        run_ranges = list(attributed_string.runs.range_iterator())
        self.assertEqual(len(run_ranges), 1)
        self.assertEqual(attributed_string, AttributedString.create("Hello Olá こんにちは"))

    def test_attributed_string_putting_types_into_questionable_places(self) -> None:
        a1 = AttributedString_PuttingTypesIntoQuestionablePlaces(x = "quxx")
        self.assertEqual("quxx", a1.x)
        self.assertEqual(42, a1.test_call())

if __name__ == "__main__":
    unittest.main()
