# Safe to run on every deploy: existing words are skipped.
words = Rails.root.join("db/data/words.txt").readlines(chomp: true).reject(&:blank?)
Word.insert_all(words.map { |word| { word: } }, unique_by: :word)
