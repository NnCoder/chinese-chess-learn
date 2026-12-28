import 'chess.dart';
import 'plum_data.dart';
import 'tangerine_data.dart';

class PlumNode {
  final Map<Move, PlumNode> children = {};
}

class PlumLesson {
  final String name;
  final String book;
  final root = PlumNode();
  PlumLesson(this.name, {this.book = '梅花谱', Map<String, String>? data}) {
    final source = (data ?? plumData)[name]!;
    final path = [root];
    final stack = <List<PlumNode>>[];
    int square(String s) =>
        s.codeUnitAt(0) - 97 + 9 * (10 - int.parse(s.substring(1)));
    for (final token in source.split(RegExp(r'\s+'))) {
      if (token == '(') {
        stack.add(List.of(path));
        path.removeLast();
      } else if (token == ')') {
        path
          ..clear()
          ..addAll(stack.removeLast());
      } else if (token.isNotEmpty) {
        final m = RegExp(r'^([a-i]\d+)([a-i]\d+)$').firstMatch(token)!;
        path.add(
          path.last.children.putIfAbsent((
            square(m[1]!),
            square(m[2]!),
          ), PlumNode.new),
        );
      }
    }
  }

  /// 主线着法缓存，避免 build 阶段重复遍历着法树分配列表。
  late final List<Move> mainLine = line();

  /// 是否属于巡河车开局（《梅花谱》第 1–5 局）；其余为过河车开局。
  bool get isRiverPatrol => mainLine.length > 6 && mainLine[6].$2 == 46;

  /// 开局分类短标签。
  String get category {
    if (book == '梅花谱') return isRiverPatrol ? '巡河车' : '过河车';
    if (name.startsWith('顺炮横车') || name.startsWith('顺炮窝心横车')) {
      return '顺炮横车';
    }
    if (name.startsWith('顺炮直车')) return '顺炮直车';
    if (name.startsWith('右炮')) return '右炮破局';
    if (name.contains('列手') || name.startsWith('列炮')) return '列手炮';
    return '屏风马';
  }

  List<Move> line([List<Move> prefix = const []]) {
    final result = List<Move>.of(prefix);
    var node = root;
    for (final m in prefix) {
      node = node.children[m]!;
    }
    while (node.children.isNotEmpty) {
      final e = node.children.entries.first;
      result.add(e.key);
      node = e.value;
    }
    return result;
  }

  /// 当前路径偏离主线的第一个分叉手索引（0 起）；仍在主线上时返回 null。
  int? divergenceIndex(List<Move> moves, int pos) {
    final limit = pos < mainLine.length ? pos : mainLine.length;
    for (int i = 0; i < limit; i++) {
      if (mainLine[i] != moves[i]) return i;
    }
    return pos > mainLine.length ? mainLine.length : null;
  }

  String explain(List<Move> moves, int pos) {
    if (pos == 0) {
      if (book == '橘中秘') {
        return '《橘中秘》得先篇 · $category · $name。观察红方如何利用先手抢占要道，并在关键分叉处对比不同变化。';
      }
      final family = isRiverPatrol ? '巡河车局' : '过河车局';
      return '《梅花谱》屏风马破当头炮 · $family · $name。先看黑方如何出马护中，再观察红车的去向。';
    }
    final main = mainLine;
    final div = divergenceIndex(moves, pos);
    if (div != null) {
      if (div < main.length && div < moves.length) {
        var b = initial;
        for (int i = 0; i < div; i++) {
          b = play(b, moves[i]);
        }
        final mainMove = notation(b, main[div]);
        final altMove = notation(b, moves[div]);
        if (pos == div + 1) {
          return '变着起点 · 此处未走主线「$mainMove」，改走「$altMove」。留意双方子力位置与先手的变化。';
        }
        return '变着研读（第${div + 1}手由「$mainMove」改为「$altMove」）。对照主线，看看这次换招改变了哪一路的攻守。';
      }
      return '变着研读 · 对照主线，看看这次换招改变了哪一路的攻守。';
    }
    if (pos == main.length) {
      return '本局读完 · 可点「恢复主线」回到分叉处切换变着，或点「从此处接着下」与电脑继续对弈。';
    }
    if (book == '橘中秘') {
      final tNote = _tangerineExplain(moves, pos);
      if (tNote.isNotEmpty) return tNote;
      var node = root;
      for (int i = 0; i < pos && node.children.containsKey(moves[i]); i++) {
        node = node.children[moves[i]]!;
      }
      if (node.children.length > 1) {
        return '关键分叉 · 此处共有 ${node.children.length} 种走法，试着切换下方变着对比攻守差异。';
      }
      return '';
    }
    if (pos == 7) {
      return moves[6].$2 == 46
          ? '红车停在己方河沿（巡河车），可沿河横移。接下来观察红兵如何打开三路线。'
          : '红车越过河界压住卒林（过河车）。留意黑方能否借退炮、飞象或跳马反击争先。';
    }
    if (pos <= 8) {
      return const {
        1: '红炮占中，以中兵为炮架瞄准黑方中卒。',
        2: '黑马跳到三路，先护住中卒，暂不与红方对架中炮。',
        3: '红马护住中兵，同时腾出八路线，让左车出动。',
        4: '挺卒给七路马开路，也为以后兑兵创造条件。',
        5: '左车移到马原来的位置，准备沿八路直出。',
        6: '黑车同样占住直线，双方的炮仍隔在两车之间。',
        8: '两匹黑马分守中卒，形似屏风。试着找出两匹马各自的马腿。',
      }[pos]!;
    }
    if (moves[6].$2 == 46 && pos <= 12) {
      return const {
            9: '红方挺三兵，借巡河车保护尝试兑掉黑方七路卒。',
            10: '黑方顺势吃兵，红车即将横移扫卒。',
            11: '巡河车横吃过河卒。红方收回一兵，也把车调到了三路。',
            12: '黑方再挺三卒，既限制红马活路，又给右翼腾出通道。',
          }[pos] ??
          '';
    }
    final specific = _lessonNotes[name]?[pos];
    if (specific != null) return specific;
    // 在没有专属讲解的分叉点给出明确提示
    var node = root;
    for (int i = 0; i < pos && node.children.containsKey(moves[i]); i++) {
      node = node.children[moves[i]]!;
    }
    if (node.children.length > 1) {
      return '关键分叉 · 此处共有 ${node.children.length} 种走法，试着切换下方变着对比后续变化。';
    }
    return '';
  }

  String _tangerineExplain(List<Move> moves, int pos) {
    if (pos == 1) {
      return category == '屏风马'
          ? '红方先跳正马，静观黑炮去向再定攻守。'
          : '红炮占中，瞄准黑方中卒，奠定当头炮主攻架势。';
    }
    if (pos == 2) {
      return switch (category) {
        '顺炮横车' || '顺炮直车' => '黑方同向架中炮形成顺炮，双方围绕中路与出车展开竞速。',
        '列手炮' => '黑方反方向架中炮形成列手炮，两翼子力交叉对攻。',
        '屏风马' => '黑方反架中炮抢攻中路，红方接下来补齐屏风马阵型。',
        _ => '黑方暂不对架中炮，改以马或象固防中路。',
      };
    }
    if (pos == 5 && (category == '顺炮横车' || category == '右炮破局')) {
      return '红方起横车（车一进一），准备经肋道调动压制黑方空虚之翼。';
    }
    if (pos == 5 && (category == '顺炮直车' || category == '列手炮')) {
      return '红方出直车（车一平二），争抢要道并封锁黑方左翼出路。';
    }
    return _tangerineNotes[name]?[pos] ?? '';
  }
}

const Map<String, Map<int, String>> _tangerineNotes = {
  '顺炮横车破直车弃马': {
    7: '红横车占肋道（车一平六），直指黑方士角与中腹。',
    8: '黑车急进过河压制马路，红方随即展开弃马抢攻经典构思。',
    14: '核心分叉：此处多达 5 种应法，可逐一比较黑方应对弃马后的得失。',
    20: '分叉点：留意红车与双炮的协同杀势，对比不同应法的结果。',
    25: '红炮平中形成收束，攻势贯穿中路。',
  },
  '顺炮横车破直车他先上马弃马': {
    8: '黑方改上边马，下方另有不同应法可供对比。',
    9: '关键分叉：红方依据黑方边马阵型选择突破路线。',
    45: '红帅进一避锋，双方经过长线对攻后收官。',
  },
  '顺炮横车破直车不食弃马': {
    11: '关键分叉：面对黑方不吃弃马，红方如何保持主动权值得细看。',
    19: '分叉点：对比两路变化中双方大子的协调度。',
  },
  '顺炮横车破直车用马（一）': {
    8: '黑方先补士加固将门，红方转而借马炮逐步施压。',
    14: '关键分叉：红方在此处有两路调子方案。',
    18: '核心分叉：此处有 3 种走法，细看马位与车线的配合。',
  },
  '顺炮横车破直车用马（二）': {
    8: '同样是黑方先补士，本局侧重另一种用马抢攻线路。',
    12: '关键分叉：比较两种过渡手对中局节奏的影响。',
    30: '终盘前夕，注意弃车破士的算路深度。',
  },
  '顺炮横车破背补士角炮': {
    8: '黑方补右士（背补士角），准备依托炮位稳守。',
    16: '核心分叉：此处有 3 种走法，对比强攻与蓄势的差异。',
  },
  '顺炮横车破先补士角炮': {
    6: '黑方早早平士角炮（炮2平4），意图封锁红车横出。',
    8: '关键分叉：红方着手拆解士角炮防线。',
    20: '核心分叉：收束阶段多达 3 种变化，留意马炮夹击。',
  },
  '顺炮窝心横车破士角炮': {
    20: '关键分叉：红车与中炮形成窝心牵制，对比分支看黑方如何化解。',
    27: '红方后炮进五吃马收官，子力配合极具古谱韵味。',
  },
  '顺炮横车破夹马炮': {
    8: '黑方跳过内马护中形成夹马炮阵势。',
    10: '核心分叉：此处共有 3 种变化，观察红方如何抢攻夹马弱点。',
  },
  '顺炮直车左炮巡河破横车': {
    7: '红方直车过河压境，左炮即将巡河协同作战。',
    12: '核心分叉：此处共有 3 种变化，细看直车与横车的互搏。',
    18: '核心分叉：3 种走法分别对应不同兑子与抢攻思路。',
  },
  '顺炮直车左炮巡河破横车夹马': {
    7: '直车压制卒林，对比下方分支看不同应对节奏。',
    15: '关键分叉：比较两路破夹马炮的变化。',
  },
  '右炮直车破左单提马士象局': {
    4: '黑方上边马形成单提马格局，下方另有分支。',
    6: '关键分叉：红方直车抢线，针对单提马弱翼施压。',
  },
  '右炮直车破右单提马士象局': {
    4: '黑方右马外跃，构成单提马士象局。',
    16: '关键分叉：中局两翼争夺，留意车炮配合。',
  },
  '右炮横车破象局': {
    6: '黑方飞象固中，红方起横车绕击薄弱肋道。',
    9: '关键分叉：比较两种横车出击路线。',
  },
  '右炮横车破缠角马象局': {
    4: '黑方跃出缠角马，阵型紧缩但出子偏慢。',
    15: '红炮直进破士，充分惩罚慢手布局。',
  },
  '大列手炮局': {
    14: '大列手炮变着极为丰富，本局共含 42 处分支；此处有 3 种核心变化。',
    18: '中局激烈对攻，3 种走法各自牵动不同路线得失。',
    35: '红车横扫控制将门，为列手炮攻防代表局。',
  },
  '小列手破大列手炮局': {
    7: '红方直车抢过河压制，与对方大列手炮展开对飙。',
    34: '全局长线对抗中的关键分叉，仔细比较子力交换。',
  },
  '列炮破敛炮': {
    6: '黑方敛炮避锋，红方直车长驱直入压迫底线。',
    16: '关键分叉：对比两路突破防线的方式。',
  },
  '列炮破补士角炮': {
    6: '黑方平炮士角防守，红车抢占底线形成牵制。',
    10: '关键分叉：比较不同进攻顺序带来的先手差异。',
  },
  '屏风马破当头炮': {
    3: '红方两马分守中兵，构成屏风马阵型迎接黑方当头炮。',
    5: '关键分叉：挺三兵疏通马路，对比另一路应招。',
    19: '中局反击分叉点，观察红方如何把防守转为反攻。',
  },
};

/// 左右镜像着法（将红方二/八路等对称开局统一比较）。
Move mirrorMove(Move m) => (
  (m.$1 ~/ 9) * 9 + (8 - m.$1 % 9),
  (m.$2 ~/ 9) * 9 + (8 - m.$2 % 9),
);

typedef OpeningMatch = ({
  String book,
  String name,
  int matchedPlies,
  bool mirrored,
});

int _treePrefixLen(PlumNode root, List<Move> moves) {
  var node = root;
  var n = 0;
  for (final m in moves) {
    final next = node.children[m];
    if (next == null) break;
    node = next;
    n++;
  }
  return n;
}

OpeningMatch? _matchBookOpening(
  String book,
  Map<String, String> data,
  List<Move> moves,
) {
  if (moves.length < 2) return null;
  final mirrored = [for (final m in moves) mirrorMove(m)];
  OpeningMatch? best;
  for (final name in data.keys) {
    final root = PlumLesson(name, book: book, data: data).root;
    final directLen = _treePrefixLen(root, moves);
    final mirrorLen = _treePrefixLen(root, mirrored);
    final useMirror = mirrorLen > directLen;
    final len = useMirror ? mirrorLen : directLen;
    if (len >= 2 && (best == null || len > best.matchedPlies)) {
      best = (book: book, name: name, matchedPlies: len, mirrored: useMirror);
    }
  }
  return best;
}

/// 在《梅花谱》八局中查找与实战开局重合度最高的谱例（至少重合 2 手）。
OpeningMatch? matchPlumOpening(List<Move> moves) =>
    _matchBookOpening('梅花谱', plumData, moves);

/// 在《梅花谱》与《橘中秘》全部谱例中查找重合度最高的开局（至少重合 2 手）。
OpeningMatch? matchManualOpening(List<Move> moves) {
  final plum = _matchBookOpening('梅花谱', plumData, moves);
  final tangerine = _matchBookOpening('橘中秘', tangerineData, moves);
  if (plum == null) return tangerine;
  if (tangerine == null) return plum;
  return tangerine.matchedPlies > plum.matchedPlies ? tangerine : plum;
}

/// 在开局课程中查找与实战开局重合度最高的课程（支持左右镜像）。
({int id, int matchedPlies, bool mirrored})? matchOpeningCourse(
  List<Move> moves,
  List courses,
  List<int> openingIds,
) {
  if (moves.isEmpty) return null;
  final mirrored = [for (final m in moves) mirrorMove(m)];
  ({int id, int matchedPlies, bool mirrored})? best;
  for (final id in openingIds) {
    final c = courses[id] as List;
    int prefixLen(List<Move> seq) {
      int n = 0;
      for (int i = 4; i < c.length && n < seq.length; i++) {
        if (decodeMove(c[i]) != seq[n]) break;
        n++;
      }
      return n;
    }

    final dLen = prefixLen(moves);
    final mLen = prefixLen(mirrored);
    final useMirror = mLen > dLen;
    final len = useMirror ? mLen : dLen;
    if (len >= 1 && (best == null || len > best.matchedPlies)) {
      best = (id: id, matchedPlies: len, mirrored: useMirror);
    }
  }
  return best;
}

const Map<String, Map<int, String>> _lessonNotes = {
  '破巡河车吃卒用炮打象': {
    13: '红炮与红车同线。炮能否借车作架，隔着它打到底象？',
    14: '黑马离开七路，红车与黑象之间不再有第二个阻挡。',
    16: '现在有两种思路：横车吃卒，或先用炮打象。试着切换下方变着对比。',
    17: '红车横吃卒，离开三路后，红炮也失去了打象的炮架。',
    19: '红车吃马深入敌营。数一数红方还有多少大子留在底线。',
    25: '红帅被迫离开底线。回看黑马如何连续调动，把取子的时间换成攻势。',
    27: '分叉点：红帅横移避锋，另有炮五进四吃卒的变化可对比。',
    32: '黑车深入红方下二路，注意它和马、炮怎样限制帅的活动范围。',
    38: '黑车退回吃掉红车，子力与攻势尽占上风，本局教学收官。',
  },
  '破炮先去象后上三路马': {
    13: '红炮平三路瞄准黑方底象，与红车形成纵向呼应。',
    15: '红炮隔车打掉黑象，先夺一子并牵动黑方中路防守。',
    16: '黑方补士护中，先稳住将门再伺机反击。',
    17: '红方改上三路正马（区别于边马），巩固中路并准备出动右车。',
    21: '关键分叉：红方进车拟横出左翼，下方另有相三进一与兵五进一两种走法。',
    25: '红车横吃黑卒抢攻，同时暴露出炮位与车线的交换风险。',
    26: '黑车进三抓吃红炮，双方进入激烈兑子阶段。',
    29: '连续交换后，黑方仍握有七路直车的渗透线路。',
    36: '黑将横移躲开牵制，反手准备借车马逼迫红帅离位。',
    40: '黑马退回调整阵型，配合车势对红方形成夹击。',
  },
  '破炮打象后换士上右马': {
    15: '红炮隔车打象，与上一局相同，考验黑方应招与红方后续选择。',
    17: '红炮不退，继续打掉黑方中士，强行兑掉黑方屏障。',
    18: '黑将平四吃炮，虽然动了将位，但换回大子后中路依然扎实。',
    21: '关键分叉：红马跃向中腹，另有车三平六与车一进一两路变着。',
    23: '红方以马换卒试图撕开中路，黑方是否回吃值得留意。',
    25: '红炮打马反击，中路形成激烈对攻。',
    29: '红车深入压制，此处有车三平七吃卒的分支可供比较。',
    35: '红方前车退吃边卒，留意黑方两翼卒兵与炮火的配合。',
    44: '黑炮平边吃掉红马，黑方多子且攻势明朗。',
  },
  '退炮破巡河车挺兵兑卒': {
    13: '红方改挺七兵，意在压制黑方三路马，而非急于平炮打象。',
    14: '黑方退炮一格，准备平炮兑车或反击红方三路车。',
    15: '关键分叉：红方跳边马让出右车路线，另有炮二平三打象的常见下法。',
    17: '红车被迫横移避开黑炮瞄准，黑方顺势活通左翼。',
    20: '黑马跃出河沿，逐步形成车马炮协同进攻。',
    23: '分叉点：红方先飞边相稳防，下方另有车六进一吃马的变化。',
    35: '红方补相巩固中防，另有炮七进六吃炮的激烈拼兑分支。',
    37: '双方连续兑炮，仔细计算交换后的子力与马位。',
    45: '红车进七压底，但黑方反手借马炮车连环反扑。',
    52: '黑车平四反吃红马，交换之后红方防线已难以兼顾。',
  },
  '退炮横车破巡河车边马': {
    13: '红方早早跳起边马，先通右车通道，再决定炮与车的去向。',
    14: '黑方依旧退炮，为平三路瞄车反击做准备。',
    16: '黑炮平三瞄准红车，迫使红车做出去留抉择。',
    19: '核心分叉：此处多达 5 种走法！主线车三平八保线，可逐一比较另外四路。',
    23: '重要分叉：红车直进六步反击，下方还有兵一进一与平炮三种思路。',
    29: '红车再横移三路准备砍象，另有退车与平八两路变着。',
    31: '红车吃象夺势，但黑方借炮打相与跃马酝酿强力反击。',
    33: '红马吃掉中路黑马，下方另有车三平四吃士的分支可对比。',
    38: '黑将直接吃掉孤军深入的红车，化解正面压力。',
    46: '黑炮进三吃相威胁红帅，攻势重新掌握在黑方手中。',
  },
  '退右炮破过河车贪吃卒': {
    9: '过河车横移压卒，直接抢吃黑方七路卒。',
    10: '黑方退右炮一格，蓄势准备调往他路反击过河车。',
    11: '关键分叉：红车退回八路，另有马二进一继续出子的走法。',
    16: '黑卒连进吃掉红兵，过河卒逐步成为中局牵制力量。',
    22: '黑炮平八与左翼子力呼应，准备对红车发难。',
    23: '红车强吃黑车，双方展开纵线对拼。',
    24: '黑方后炮直进吃回红车，保持子力均衡并抢占主动。',
    27: '红车再吃黑马，注意黑方过河卒与炮的反击空间。',
    29: '分叉点：红炮平三吃卒，另有炮五进四吃中卒的变着可比较。',
    34: '黑车长驱直入吃炮，直逼红方底线防卫。',
  },
  '飞象进马破过河车边马': {
    9: '面对过河车，红方先跳边马打通右翼，暂不急着横车吃卒。',
    10: '黑方飞象固防，稳住底线与中路。',
    11: '红车横移吃掉七路卒，先捞实利。',
    12: '黑马进六路盘旋，既护中路又瞄准反击红车。',
    13: '关键分叉：红方挺七兵限制黑马，另有车七退二与车七平八两种避让。',
    15: '红炮打掉中卒抢攻，同时给黑方留下了反扑底线的机会。',
    19: '红车平四继续逼压，但自身边路防守略显空虚。',
    23: '红车退一吃掉黑马，双方进入对攻抢速阶段。',
    26: '黑炮平中吃掉红炮，瞬间打穿红方中防。',
    28: '黑车直插底线，控制要道取得明显优势。',
  },
  '挺马前卒破直横车边马': {
    9: '红方先跳边马，为右翼横车（车一进一）腾出空间。',
    10: '黑方同样飞象巩固底防，从容应对红方双车布局。',
    11: '红方起横车（直横车配伍），准备经肋道增援攻势。',
    12: '黑方挺马前三卒，开活马路并准备兑兵反击。',
    13: '关键分叉：红方横车平四占肋，另有车八平七吃卒的传统变化。',
    16: '黑马跃出吃兵，主动借马势冲击红方中腹。',
    25: '红车进一吃掉黑马，但黑炮随即反打红车。',
    27: '双方车炮激烈交换，局面转入复杂中残局。',
    29: '分叉点：红兵三进一吃卒，下方另有车八退四的稳健变化。',
    36: '黑马进中吃相，打乱红方防线。',
    44: '黑车平五吃掉中炮，进一步扩大子力优势。',
  },
};
