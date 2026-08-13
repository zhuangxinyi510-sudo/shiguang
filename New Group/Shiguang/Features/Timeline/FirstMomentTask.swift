import Foundation

enum FirstMomentCategory: String, CaseIterable, Hashable, Sendable {
  case connection
  case language
  case movement
  case hands
  case selfCare
  case exploration

  var title: String {
    switch self {
    case .connection: "笑脸与陪伴"
    case .language: "声音与语言"
    case .movement: "翻身到奔跑"
    case .hands: "小手与创作"
    case .selfCare: "吃饭与自理"
    case .exploration: "探索与想象"
    }
  }

  var systemImage: String {
    switch self {
    case .connection: "heart.fill"
    case .language: "bubble.left.and.bubble.right.fill"
    case .movement: "figure.run"
    case .hands: "hand.draw.fill"
    case .selfCare: "fork.knife"
    case .exploration: "sparkles"
    }
  }
}

/// A recordable inspiration catalog distilled from CDC Learn the Signs. Act Early
/// milestones (2 months through 5 years) and UNICEF Parenting milestones.
/// It intentionally carries no age deadline, score, or diagnostic meaning.
struct FirstMomentTask: Identifiable, Hashable, Sendable {
  let id: String
  let category: FirstMomentCategory
  let title: String

  var composerTitle: String {
    "宝宝\(title)"
  }

  var completionTag: String {
    "\(GrowthRecordTag.firstMomentTaskPrefix)\(id)"
  }

  func matches(_ record: GrowthRecord) -> Bool {
    record.tags.contains {
      $0.trimmingCharacters(in: .whitespacesAndNewlines) == completionTag
    }
  }

  static let all: [Self] = connection + language + movement + hands + selfCare + exploration

  static func tasks(in category: FirstMomentCategory) -> [Self] {
    all.filter { $0.category == category }
  }

  private static func task(
    _ id: String,
    _ category: FirstMomentCategory,
    _ title: String
  ) -> Self {
    Self(id: id, category: category, title: title)
  }

  private static let connection: [Self] = [
    task("look_at_you", .connection, "第一次认真看着你"),
    task("smile", .connection, "第一次对你微笑"),
    task("seek_attention", .connection, "第一次主动逗你注意"),
    task("laugh", .connection, "第一次笑出声"),
    task("recognize_people", .connection, "第一次认出熟悉的人"),
    task("respond_name", .connection, "第一次回应自己的名字"),
    task("peekaboo", .connection, "第一次玩躲猫猫笑起来"),
    task("wave_bye", .connection, "第一次挥手说再见"),
    task("clap", .connection, "第一次开心地拍手"),
    task("hug_kiss", .connection, "第一次主动抱抱或亲亲"),
    task("point_interest", .connection, "第一次指给你看有趣的东西"),
    task("play_with_children", .connection, "第一次和小朋友一起玩"),
    task("comfort_others", .connection, "第一次安慰别人"),
  ]

  private static let language: [Self] = [
    task("first_word", .language, "第一次说话"),
    task("call_parents", .language, "第一次叫妈妈或爸爸"),
    task("call_family", .language, "第一次叫出家人的称呼"),
    task("non_cry_sound", .language, "第一次发出哭声以外的声音"),
    task("babble", .language, "第一次咿咿呀呀"),
    task("sound_turn_taking", .language, "第一次和你轮流发声"),
    task("imitate_sound", .language, "第一次模仿听到的声音"),
    task("mama_baba_sound", .language, "第一次发出 ma 或 ba 的音"),
    task("nod_shake", .language, "第一次用点头或摇头表达"),
    task("two_word_phrase", .language, "第一次说两个词的短句"),
    task("say_own_name", .language, "第一次说出自己的名字"),
    task("ask_questions", .language, "第一次问谁、什么、哪里或为什么"),
    task("long_sentence", .language, "第一次说四个词以上的句子"),
    task("share_day", .language, "第一次讲白天发生的事"),
    task("tell_story", .language, "第一次完整讲一个小故事"),
  ]

  private static let movement: [Self] = [
    task("lift_head", .movement, "第一次趴着抬起头"),
    task("roll_over", .movement, "第一次翻身"),
    task("supported_sit", .movement, "第一次撑着坐"),
    task("sit_independently", .movement, "第一次自己坐稳"),
    task("crawl", .movement, "第一次爬行"),
    task("pull_to_stand", .movement, "第一次扶着站起来"),
    task("cruise", .movement, "第一次扶着家具挪步"),
    task("stand", .movement, "第一次站起来"),
    task("first_steps", .movement, "第一次迈出脚步"),
    task("walk", .movement, "第一次独立走路"),
    task("climb_chair", .movement, "第一次自己爬上或爬下椅子"),
    task("stairs", .movement, "第一次走上台阶"),
    task("run", .movement, "第一次跑起来"),
    task("kick_ball", .movement, "第一次踢球"),
    task("jump_two_feet", .movement, "第一次双脚跳起来"),
    task("catch_ball", .movement, "第一次接住大球"),
    task("hop_one_foot", .movement, "第一次单脚跳"),
  ]

  private static let hands: [Self] = [
    task("hold_toy", .hands, "第一次握住玩具"),
    task("reach_grab", .hands, "第一次伸手抓想要的东西"),
    task("transfer_hand", .hands, "第一次把东西换到另一只手"),
    task("pincer_grasp", .hands, "第一次用拇指和食指捏起小东西"),
    task("bang_objects", .hands, "第一次把两个东西敲在一起"),
    task("container", .hands, "第一次把东西放进容器"),
    task("stack_blocks", .hands, "第一次叠起积木"),
    task("turn_pages", .hands, "第一次自己翻书"),
    task("twist_open", .hands, "第一次拧旋钮或打开盖子"),
    task("scribble", .hands, "第一次涂鸦"),
    task("string_beads", .hands, "第一次串起珠子或大孔物品"),
    task("draw_circle", .hands, "第一次画出圆形"),
    task("pencil_grip", .hands, "第一次用手指握住蜡笔或铅笔"),
    task("draw_person", .hands, "第一次画出一个人"),
    task("write_name", .hands, "第一次写出自己名字里的字"),
  ]

  private static let selfCare: [Self] = [
    task("solid_food", .selfCare, "第一次尝试辅食"),
    task("finger_feed", .selfCare, "第一次自己抓着吃"),
    task("open_cup", .selfCare, "第一次从敞口杯喝水"),
    task("hold_cup", .selfCare, "第一次自己端杯喝水"),
    task("try_spoon", .selfCare, "第一次尝试用勺子"),
    task("spoon_feed", .selfCare, "第一次自己用勺子吃饭"),
    task("fork", .selfCare, "第一次使用叉子"),
    task("help_dress", .selfCare, "第一次配合穿衣"),
    task("wash_hands", .selfCare, "第一次伸手让大人洗手"),
    task("undress", .selfCare, "第一次自己脱下简单衣物"),
    task("dress", .selfCare, "第一次自己穿上简单衣物"),
    task("buttons", .selfCare, "第一次解开或扣上纽扣"),
    task("chores", .selfCare, "第一次帮忙做简单家务"),
  ]

  private static let exploration: [Self] = [
    task("mirror", .exploration, "第一次对着镜子看自己"),
    task("hidden_object", .exploration, "第一次找到被藏起来的东西"),
    task("simple_direction", .exploration, "第一次听懂并完成简单指令"),
    task("object_use", .exploration, "第一次正确使用杯子、书或电话玩具"),
    task("pretend_play", .exploration, "第一次玩角色扮演"),
    task("combine_toys", .exploration, "第一次把两种玩具组合起来玩"),
    task("two_step_direction", .exploration, "第一次完成两步指令"),
    task("color", .exploration, "第一次认出一种颜色"),
    task("count_ten", .exploration, "第一次数到 10"),
    task("recognize_symbols", .exploration, "第一次认出数字或字母"),
  ]
}
