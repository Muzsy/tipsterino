/// Lower case, without accents and punctuation, to compare names.
String plainLetters(String text) {
  const from = 'áàâãäåçéèêëíìîïñóòôõöőøúùûüűý';
  const to = 'aaaaaaceeeeiiiinooooooouuuuuy';
  return text
      .toLowerCase()
      .split('')
      .map((letter) {
        final index = from.indexOf(letter);
        return index < 0 ? letter : to[index];
      })
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}
