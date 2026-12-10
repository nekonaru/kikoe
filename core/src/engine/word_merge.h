#ifndef KIKOE_WORD_MERGE_H
#define KIKOE_WORD_MERGE_H

#include "segment.h"

#include <cctype>
#include <string>
#include <utility>
#include <vector>

namespace kikoe {

// Appends one Whisper token to the word list, merging sub-word pieces.
// GPT-2 BPE starts a new word with a leading space, so " Amer" followed by
// "icans" becomes the single word " Americans". Tokens without a leading
// space continue the previous word, which keeps punctuation attached.
inline void append_token_to_words(std::vector<Word>& words,
                                  const std::string& token,
                                  int64_t t0,
                                  int64_t t1)
{
    if (token.empty() || token[0] == '<') return; // special tokens
    const bool starts_word = std::isspace(static_cast<unsigned char>(token[0])) != 0;
    if (starts_word || words.empty()) {
        Word word;
        word.start_ms = t0;
        word.end_ms = t1;
        word.text = token;
        words.push_back(std::move(word));
    } else {
        words.back().text += token;
        words.back().end_ms = t1;
    }
}

// Trims each word and drops entries that became empty, such as a lone space.
inline void finalize_words(std::vector<Word>& words)
{
    std::vector<Word> out;
    out.reserve(words.size());
    for (auto& word : words) {
        size_t begin = 0, end = word.text.size();
        while (begin < end && std::isspace(static_cast<unsigned char>(word.text[begin]))) ++begin;
        while (end > begin && std::isspace(static_cast<unsigned char>(word.text[end - 1]))) --end;
        word.text = word.text.substr(begin, end - begin);
        if (!word.text.empty()) out.push_back(std::move(word));
    }
    words.swap(out);
}

} // namespace kikoe

#endif // KIKOE_WORD_MERGE_H
