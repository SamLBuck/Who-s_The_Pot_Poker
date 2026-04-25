class Card {
  const Card({required this.rank, required this.suit});

  final String rank;
  final String suit;

  factory Card.fromJson(Map<String, dynamic> json) {
    return Card(
      rank: json['rank']?.toString() ?? '',
      suit: json['suit']?.toString() ?? '',
    );
  }

  String get rankSymbol {
    switch (rank) {
      case 'TWO':
        return '2';
      case 'THREE':
        return '3';
      case 'FOUR':
        return '4';
      case 'FIVE':
        return '5';
      case 'SIX':
        return '6';
      case 'SEVEN':
        return '7';
      case 'EIGHT':
        return '8';
      case 'NINE':
        return '9';
      case 'TEN':
        return '10';
      case 'JACK':
        return 'J';
      case 'QUEEN':
        return 'Q';
      case 'KING':
        return 'K';
      case 'ACE':
        return 'A';
      default:
        return rank;
    }
  }

  String get suitSymbol {
    switch (suit) {
      case 'CLUBS':
        return '\u2663';
      case 'DIAMONDS':
        return '\u2666';
      case 'HEARTS':
        return '\u2665';
      case 'SPADES':
        return '\u2660';
      default:
        return suit;
    }
  }

  bool get isRed => suit == 'HEARTS' || suit == 'DIAMONDS';
}
