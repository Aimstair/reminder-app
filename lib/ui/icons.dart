/// App icons: Phosphor (design-direction.md §3, decided 2026-10-08), MIT — fonts vendored in
/// assets/fonts (the phosphor_flutter package doesn't build on current Flutter). One place to swap the set.
/// Regular weight for line icons; Fill only where a solid shape is meant (status ticks, dots).
library;

import 'package:flutter/widgets.dart';
import 'package:reminder_core/reminder_core.dart';

abstract final class AppIcons {
  static const IconData add = IconData(0xe3d4, fontFamily: 'Phosphor'); // plus
  static const IconData alert = IconData(0xe0ce, fontFamily: 'Phosphor'); // bell
  static const IconData alerts = IconData(0xe5e8, fontFamily: 'Phosphor'); // bellRinging
  static const IconData anniversary = IconData(0xe2a8, fontFamily: 'Phosphor'); // heart
  static const IconData appearance = IconData(0xe6c8, fontFamily: 'Phosphor'); // palette
  static const IconData paintBrush = IconData(0xe6f0, fontFamily: 'Phosphor'); // THM-9 top bar
  static const IconData attach = IconData(0xe39a, fontFamily: 'Phosphor'); // paperclip
  static const IconData file = IconData(0xe230, fontFamily: 'Phosphor'); // file
  static const IconData fileAudio = IconData(0xea20, fontFamily: 'Phosphor'); // fileAudio
  static const IconData fileDoc = IconData(0xeb1e, fontFamily: 'Phosphor'); // fileDoc
  static const IconData fileImage = IconData(0xe2ca, fontFamily: 'Phosphor'); // image
  static const IconData filePdf = IconData(0xe702, fontFamily: 'Phosphor'); // filePdf
  static const IconData fileSheet = IconData(0xeb22, fontFamily: 'Phosphor'); // fileXls
  static const IconData fileSlides = IconData(0xeb20, fontFamily: 'Phosphor'); // filePpt
  static const IconData fileVideo = IconData(0xea22, fontFamily: 'Phosphor'); // fileVideo
  static const IconData fileZip = IconData(0xe958, fontFamily: 'Phosphor'); // fileZip
  static const IconData notes = IconData(0xe34c, fontFamily: 'Phosphor'); // notePencil
  static const IconData openExternal = IconData(0xe5de, fontFamily: 'Phosphor'); // arrowSquareOut
  static const IconData sparkle = IconData(0xe6a2, fontFamily: 'Phosphor'); // sparkle
  static const IconData trophy = IconData(0xe67e, fontFamily: 'Phosphor'); // trophy
  static const IconData lastUsed = IconData(0xe1a0, fontFamily: 'Phosphor'); // clockCounterClockwise
  static const IconData calendarCheck = IconData(0xe712, fontFamily: 'Phosphor'); // calendarCheck
  static const IconData star = IconData(0xe46a, fontFamily: 'Phosphor'); // star
  static const IconData memorial = IconData(0xe6cc, fontFamily: 'Phosphor'); // flowerLotus
  static const IconData celebration = IconData(0xe81a, fontFamily: 'Phosphor'); // confetti
  static const IconData social = IconData(0xeaca, fontFamily: 'Phosphor'); // champagne
  static const IconData handshake = IconData(0xe582, fontFamily: 'Phosphor'); // handshake
  // Filled shapes for the home-card illustrations (VW-15, DS16).
  static const IconData heartSolid = IconData(0xe2a8, fontFamily: 'PhosphorFill'); // heart
  static const IconData starSolid = IconData(0xe46a, fontFamily: 'PhosphorFill'); // star
  static const IconData sparkleSolid = IconData(0xe6a2, fontFamily: 'PhosphorFill'); // sparkle
  static const IconData treeSolid = IconData(0xe6dc, fontFamily: 'PhosphorFill'); // treeEvergreen
  static const IconData champagneSolid = IconData(0xeaca, fontFamily: 'PhosphorFill'); // champagne
  static const IconData lotusSolid = IconData(0xe6cc, fontFamily: 'PhosphorFill'); // flowerLotus
  static const IconData confettiSolid = IconData(0xe81a, fontFamily: 'PhosphorFill'); // confetti
  static const IconData ghostSolid = IconData(0xe62a, fontFamily: 'PhosphorFill'); // ghost
  static const IconData eggSolid = IconData(0xe812, fontFamily: 'PhosphorFill'); // egg
  static const IconData appointment = IconData(0xe570, fontFamily: 'Phosphor'); // firstAidKit
  static const IconData autoAdd = IconData(0xe4d0, fontFamily: 'Phosphor'); // userPlus
  static const IconData backup = IconData(0xe00c, fontFamily: 'Phosphor'); // archive
  static const IconData bag = IconData(0xe0b0, fontFamily: 'Phosphor'); // bag
  static const IconData battery = IconData(0xe0ba, fontFamily: 'Phosphor'); // batteryCharging
  static const IconData bill = IconData(0xe3ec, fontFamily: 'Phosphor'); // receipt
  static const IconData birthday = IconData(0xe780, fontFamily: 'Phosphor'); // cake
  static const IconData calendar = IconData(0xe10a, fontFamily: 'Phosphor'); // calendarBlank
  static const IconData calendarOff = IconData(0xe10c, fontFamily: 'Phosphor'); // calendarX
  static const IconData calendarView = IconData(0xe10a, fontFamily: 'Phosphor'); // calendarBlank
  static const IconData call = IconData(0xe3b8, fontFamily: 'Phosphor'); // phone
  static const IconData chat = IconData(0xe17a, fontFamily: 'Phosphor'); // chatText
  static const IconData check = IconData(0xe182, fontFamily: 'Phosphor'); // check
  static const IconData clockSmall = IconData(0xe19a, fontFamily: 'Phosphor'); // clock
  static const IconData close = IconData(0xe4f6, fontFamily: 'Phosphor'); // x
  static const IconData collapse = IconData(0xe13c, fontFamily: 'Phosphor'); // caretUp
  static const IconData contactRemoved = IconData(0xe4ce, fontFamily: 'Phosphor'); // userMinus
  static const IconData custom = IconData(0xe434, fontFamily: 'Phosphor'); // slidersHorizontal
  static const IconData day = IconData(0xe472, fontFamily: 'Phosphor'); // sun
  static const IconData dayView = IconData(0xe7b2, fontFamily: 'Phosphor'); // calendarDot
  static const IconData delete = IconData(0xe4a6, fontFamily: 'Phosphor'); // trash
  static const IconData diagnostics = IconData(0xe2ac, fontFamily: 'Phosphor'); // heartbeat
  static const IconData digest = IconData(0xe5b6, fontFamily: 'Phosphor'); // sunHorizon
  static const IconData disconnect = IconData(0xe2e4, fontFamily: 'Phosphor'); // linkBreak
  static const IconData document = IconData(0xe23a, fontFamily: 'Phosphor'); // fileText
  static const IconData done = IconData(0xe184, fontFamily: 'Phosphor'); // checkCircle
  static const IconData dot = IconData(0xe18a, fontFamily: 'PhosphorFill'); // circle
  static const IconData dropDown = IconData(0xe136, fontFamily: 'Phosphor'); // caretDown
  static const IconData edit = IconData(0xe3b4, fontFamily: 'Phosphor'); // pencilSimple
  static const IconData endTime = IconData(0xe2b8, fontFamily: 'Phosphor'); // hourglassMedium
  static const IconData error = IconData(0xe4e2, fontFamily: 'Phosphor'); // warningCircle
  static const IconData evening = IconData(0xe58e, fontFamily: 'Phosphor'); // moonStars
  static const IconData event = IconData(0xe8b2, fontFamily: 'Phosphor'); // calendarStar
  static const IconData expand = IconData(0xe136, fontFamily: 'Phosphor'); // caretDown
  static const IconData exportFile = IconData(0xeaf0, fontFamily: 'Phosphor'); // export
  static const IconData feedback = IconData(0xe168, fontFamily: 'Phosphor'); // chatCircle
  static const IconData fitness = IconData(0xe0b6, fontFamily: 'Phosphor'); // barbell
  static const IconData food = IconData(0xe262, fontFamily: 'Phosphor'); // forkKnife
  static const IconData gift = IconData(0xe276, fontFamily: 'Phosphor'); // gift
  static const IconData giftSolid = IconData(0xe276, fontFamily: 'PhosphorFill'); // gift (fill) — occasion card art
  static const IconData help = IconData(0xe3e8, fontFamily: 'Phosphor'); // question
  static const IconData importFile = IconData(0xe20c, fontFamily: 'Phosphor'); // downloadSimple
  static const IconData info = IconData(0xe2ce, fontFamily: 'Phosphor'); // info
  static const IconData licenses = IconData(0xe23a, fontFamily: 'Phosphor'); // fileText
  static const IconData link = IconData(0xe2e2, fontFamily: 'Phosphor'); // link
  static const IconData listView = IconData(0xe2f2, fontFamily: 'Phosphor'); // listBullets
  static const IconData meeting = IconData(0xe68e, fontFamily: 'Phosphor'); // usersThree
  static const IconData mic = IconData(0xe326, fontFamily: 'Phosphor'); // microphone
  static const IconData menu = IconData(0xe484, fontFamily: 'Phosphor'); // textAlignLeft (mockup hamburger)
  static const IconData minus = IconData(0xe32a, fontFamily: 'Phosphor'); // minus
  static const IconData monthGrid = IconData(0xe476, fontFamily: 'Phosphor'); // table
  static const IconData monthView = IconData(0xe7b4, fontFamily: 'Phosphor'); // calendarDots
  static const IconData nag = IconData(0xe038, fontFamily: 'Phosphor'); // arrowCounterClockwise
  static const IconData next = IconData(0xe13a, fontFamily: 'Phosphor'); // caretRight
  static const IconData nextWeek = IconData(0xe108, fontFamily: 'Phosphor'); // calendar
  static const IconData night = IconData(0xe330, fontFamily: 'PhosphorFill'); // moon
  static const IconData nightOut = IconData(0xe31c, fontFamily: 'Phosphor'); // martini
  static const IconData notifications = IconData(0xe0ce, fontFamily: 'Phosphor'); // bell
  static const IconData notificationsOff = IconData(0xe0d4, fontFamily: 'Phosphor'); // bellSlash
  static const IconData ok = IconData(0xe184, fontFamily: 'PhosphorFill'); // checkCircle
  static const IconData personal = IconData(0xe4c2, fontFamily: 'Phosphor'); // user
  static const IconData pickDate = IconData(0xe714, fontFamily: 'Phosphor'); // calendarPlus
  static const IconData plane = IconData(0xe5d6, fontFamily: 'Phosphor'); // airplaneTilt
  static const IconData precise = IconData(0xe492, fontFamily: 'Phosphor'); // timer
  static const IconData preciseOff = IconData(0xe492, fontFamily: 'Phosphor'); // timer
  static const IconData previous = IconData(0xe138, fontFamily: 'Phosphor'); // caretLeft
  static const IconData privacy = IconData(0xe40c, fontFamily: 'Phosphor'); // shieldCheck
  static const IconData reliability = IconData(0xe606, fontFamily: 'Phosphor'); // sealCheck
  static const IconData remove = IconData(0xe32c, fontFamily: 'Phosphor'); // minusCircle
  static const IconData renewal = IconData(0xe094, fontFamily: 'Phosphor'); // arrowsClockwise
  static const IconData repeat = IconData(0xe3f6, fontFamily: 'Phosphor'); // repeat
  static const IconData reschedule = IconData(0xe19e, fontFamily: 'Phosphor'); // clockClockwise
  static const IconData review = IconData(0xeadc, fontFamily: 'Phosphor'); // listChecks
  static const IconData scheduleView = IconData(0xe5a2, fontFamily: 'Phosphor'); // rows
  static const IconData search = IconData(0xe30c, fontFamily: 'Phosphor'); // magnifyingGlass
  static const IconData send = IconData(0xe396, fontFamily: 'Phosphor'); // paperPlaneRight
  static const IconData settings = IconData(0xe270, fontFamily: 'Phosphor'); // gear
  static const IconData share = IconData(0xeaf0, fontFamily: 'Phosphor'); // export
  static const IconData skip = IconData(0xe5a6, fontFamily: 'Phosphor'); // skipForward
  static const IconData snooze = IconData(0xe5ee, fontFamily: 'Phosphor'); // bellZ
  static const IconData sound = IconData(0xe33c, fontFamily: 'Phosphor'); // musicNote
  static const IconData stop = IconData(0xe46e, fontFamily: 'PhosphorFill'); // stopCircle
  static const IconData sun = IconData(0xe472, fontFamily: 'PhosphorFill'); // sun
  static const IconData task = IconData(0xe184, fontFamily: 'Phosphor'); // checkCircle
  static const IconData time = IconData(0xe19a, fontFamily: 'Phosphor'); // clock
  static const IconData timeZone = IconData(0xe288, fontFamily: 'Phosphor'); // globe
  static const IconData tooth = IconData(0xe9cc, fontFamily: 'Phosphor'); // tooth
  static const IconData travel = IconData(0xe504, fontFamily: 'Phosphor'); // airplaneTakeoff
  static const IconData undo = IconData(0xe08a, fontFamily: 'Phosphor'); // arrowUUpLeft
  static const IconData video = IconData(0xe4da, fontFamily: 'Phosphor'); // videoCamera
  static const IconData waiting = IconData(0xe2b4, fontFamily: 'Phosphor'); // hourglassHigh
  static const IconData warning = IconData(0xe4e0, fontFamily: 'Phosphor'); // warning
  static const IconData work = IconData(0xe0ee, fontFamily: 'Phosphor'); // briefcase

  // ---- places (LOC-*, DS17) ----
  static const IconData place = IconData(0xe316, fontFamily: 'Phosphor'); // mapPin
  static const IconData arrive = IconData(0xe428, fontFamily: 'Phosphor'); // signIn
  static const IconData leave = IconData(0xe42a, fontFamily: 'Phosphor'); // signOut
  static const IconData recenter = IconData(0xeade, fontFamily: 'Phosphor'); // navigationArrow
  static const IconData myLocation = IconData(0xe1d6, fontFamily: 'Phosphor'); // crosshair
  static const IconData pause = IconData(0xe39e, fontFamily: 'Phosphor'); // pause
  static const IconData more = IconData(0xe1fe, fontFamily: 'Phosphor'); // dotsThree

  // Pro & themes (S-59, S-70, S-73)
  static const IconData deviceMobile = IconData(0xe1e0, fontFamily: 'Phosphor'); // deviceMobile
  static const IconData infinity = IconData(0xe634, fontFamily: 'Phosphor'); // infinity
  static const IconData handHeart = IconData(0xe810, fontFamily: 'Phosphor'); // handHeart
  static const IconData crownSolid = IconData(0xe614, fontFamily: 'PhosphorFill'); // crown
  static const IconData camera = IconData(0xe10e, fontFamily: 'Phosphor'); // camera
  static const IconData chatCircle = IconData(0xe168, fontFamily: 'Phosphor'); // chatCircle
}

/// LOC-1: a place's icon; [solid] for pins and tiles.
IconData placeIcon(PlaceIcon i, {bool solid = false}) => solid
    ? switch (i) {
        PlaceIcon.home => const IconData(0xe2c2, fontFamily: 'PhosphorFill'), // house
        PlaceIcon.work => const IconData(0xe0ee, fontFamily: 'PhosphorFill'), // briefcase
        PlaceIcon.store => const IconData(0xe41e, fontFamily: 'PhosphorFill'), // shoppingCart
        PlaceIcon.gym => const IconData(0xe0b6, fontFamily: 'PhosphorFill'), // barbell
        PlaceIcon.school => const IconData(0xe62c, fontFamily: 'PhosphorFill'), // graduationCap
        PlaceIcon.food => const IconData(0xe262, fontFamily: 'PhosphorFill'), // forkKnife
        PlaceIcon.health => const IconData(0xe56e, fontFamily: 'PhosphorFill'), // firstAid
        PlaceIcon.parking => const IconData(0xe112, fontFamily: 'PhosphorFill'), // car
        PlaceIcon.travel => const IconData(0xe5d6, fontFamily: 'PhosphorFill'), // airplaneTilt
        PlaceIcon.worship => const IconData(0xecea, fontFamily: 'PhosphorFill'), // church
        PlaceIcon.heart => const IconData(0xe2a8, fontFamily: 'PhosphorFill'), // heart
        PlaceIcon.pin => const IconData(0xe316, fontFamily: 'PhosphorFill'), // mapPin
      }
    : switch (i) {
        PlaceIcon.home => const IconData(0xe2c2, fontFamily: 'Phosphor'),
        PlaceIcon.work => const IconData(0xe0ee, fontFamily: 'Phosphor'),
        PlaceIcon.store => const IconData(0xe41e, fontFamily: 'Phosphor'),
        PlaceIcon.gym => const IconData(0xe0b6, fontFamily: 'Phosphor'),
        PlaceIcon.school => const IconData(0xe62c, fontFamily: 'Phosphor'),
        PlaceIcon.food => const IconData(0xe262, fontFamily: 'Phosphor'),
        PlaceIcon.health => const IconData(0xe56e, fontFamily: 'Phosphor'),
        PlaceIcon.parking => const IconData(0xe112, fontFamily: 'Phosphor'),
        PlaceIcon.travel => const IconData(0xe5d6, fontFamily: 'Phosphor'),
        PlaceIcon.worship => const IconData(0xecea, fontFamily: 'Phosphor'),
        PlaceIcon.heart => const IconData(0xe2a8, fontFamily: 'Phosphor'),
        PlaceIcon.pin => const IconData(0xe316, fontFamily: 'Phosphor'),
      };

/// Icon for an item's tile (DS11 rows): bill → receipt, shopping → bag, call → phone…
IconData glyphIcon(ItemGlyph g) => switch (g) {
  ItemGlyph.task => AppIcons.task,
  ItemGlyph.meeting => AppIcons.meeting,
  ItemGlyph.video => AppIcons.video,
  ItemGlyph.event => AppIcons.event,
  ItemGlyph.gift => AppIcons.gift,
  ItemGlyph.bill => AppIcons.bill,
  ItemGlyph.shopping => AppIcons.bag,
  ItemGlyph.call => AppIcons.call,
  ItemGlyph.tooth => AppIcons.tooth,
  ItemGlyph.medical => AppIcons.appointment,
  ItemGlyph.food => AppIcons.food,
  ItemGlyph.document => AppIcons.document,
  ItemGlyph.fitness => AppIcons.fitness,
  ItemGlyph.travel => AppIcons.plane,
  ItemGlyph.renewal => AppIcons.renewal,
  ItemGlyph.trial => AppIcons.precise,
  ItemGlyph.nightOut => AppIcons.nightOut,
  ItemGlyph.anniversary => AppIcons.anniversary,
  ItemGlyph.holiday => AppIcons.star,
  ItemGlyph.memorial => AppIcons.memorial,
  ItemGlyph.celebration => AppIcons.celebration,
};

/// SUB-1 picker icons; null = "Other" (the type's plain icon).
IconData subKindIcon(SubKind? s, Kind kind) => switch (s) {
  SubKind.birthday => AppIcons.gift,
  SubKind.anniversary => AppIcons.anniversary,
  SubKind.holiday => AppIcons.star,
  SubKind.memorial => AppIcons.memorial,
  SubKind.video => AppIcons.video,
  SubKind.inPerson => AppIcons.meeting,
  SubKind.phone => AppIcons.call,
  SubKind.appointment => AppIcons.appointment,
  SubKind.travel => AppIcons.plane,
  SubKind.social => AppIcons.social,
  null => switch (kind) {
    Kind.occasion => AppIcons.celebration,
    Kind.meeting => AppIcons.handshake,
    Kind.event => AppIcons.event,
    Kind.task || Kind.bill => AppIcons.task,
    Kind.place => AppIcons.place,
  },
};
