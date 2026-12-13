import SwiftUI

enum AppLang: String, CaseIterable, Identifiable {
    case uz = "UZ"
    case ru = "RU"
    case en = "EN"
    var id: String { rawValue }
}

struct PublicFeedResponse: Codable {
    let ok: Bool
    let region: String
    let totalPlayers: Int
    let queues: [String: Int]
    let leaderboard: [LeaderPlayer]
    let matches: [MatchItem]
    let tournaments: [TournamentItem]?
    let teams: [TeamItem]?
    let season: Int?
}

struct LeaderPlayer: Codable, Identifiable {
    var id: String { cf_id }
    let rank: Int
    let nickname: String
    let cf_id: String
    let elo: Int
    let wins: Int
    let losses: Int
    let streak: Int
    let trust_score: Int?
    let eq_nick: String?
    let eq_frame: String?
    let eq_title: String?
    let eq_cava: String?
    let avatar_url: String?
    let is_vip: Bool?

    var winRate: Int {
        let tot = wins + losses
        return tot > 0 ? Int(round(Double(wins) / Double(tot) * 100.0)) : 0
    }
}

struct MatchItem: Codable, Identifiable {
    let id: Int
    let mode: String
    let status: String
    let map_name: String?
    let score_a: Int
    let score_b: Int
    let elo_delta: Int?
    let cap_a: String
    let cap_b: String
    let team_a_names: String?
    let team_b_names: String?
}

struct TournamentItem: Codable, Identifiable {
    let id: Int
    let title: String
    let mode: String
    let prize: String
    let max_players: Int
    let reg_count: Int?
    let start_text: String
    let status: String
    let joined: Bool?
}

struct TeamItem: Codable, Identifiable {
    let id: Int
    let name: String
    let tag: String
    let elo: Int
    let wins: Int
    let losses: Int
    let members_count: Int
    let captain_cf_id: String?
}

struct PlayerSearchResponse: Codable {
    let ok: Bool
    let players: [LeaderPlayer]?
}

struct PlayerDetailResponse: Codable {
    let ok: Bool
    let player: PlayerDetail?
    let social: SocialInfo?
    let mapStats: [MapStat]?
    let recent: [RecentMatch]?
}

struct PlayerDetail: Codable {
    let nickname: String
    let cf_id: String
    let elo: Int
    let level: Int
    let rank: Int
    let wins: Int
    let losses: Int
    let streak: Int
    let trust_score: Int
    let hosted_count: Int
    let is_vip: Bool?
    let bio: String?
}

struct SocialInfo: Codable {
    let likes: Int
    let dislikes: Int
    let comments: [ProfileComment]?
}

struct ProfileComment: Codable, Identifiable {
    let id: Int
    let author_nick: String
    let author_cf_id: String
    let body: String
}

struct MapStat: Codable, Identifiable {
    var id: String { map }
    let map: String
    let played: Int
    let wins: Int
    let losses: Int
    let wr: Int
}

struct RecentMatch: Codable, Identifiable {
    let id: Int
    let mode: String
    let map_name: String?
    let score_a: Int
    let score_b: Int
    let won: Bool
    let elo_delta: Int
}

struct IosLoginResponse: Codable {
    let ok: Bool
    let token: String?
    let nickname: String?
    let cf_id: String?
    let error: String?
}

struct ActionResponse: Codable {
    let ok: Bool
    let error: String?
    let nick: String?
    let myVote: Int?
}

struct WebAppStateResponse: Codable {
    let ok: Bool
    let authenticated: Bool
    let starsPrice: Int?
    let player: MyPlayerProfile?
    let inQueue: QueueState?
    let activeMatch: ActiveMatchState?
    let tournaments: [TournamentItem]?
    let myTeam: MyTeamState?
    let dailyQuest: DailyQuestState?
    let battlePass: BattlePassState?
    let referrals: ReferralState?
    let duels: [DuelItem]?
}

struct MyPlayerProfile: Codable {
    let nickname: String
    let cf_id: String
    let elo: Int
    let level: Int
    let rank: Int
    let wins: Int
    let losses: Int
    let streak: Int
    let trust_score: Int
    let match_tickets: Int
    let mvp_count: Int?
    let is_vip: Bool?
    let bio: String?
    let owned_cosmetics: [String]?
}

struct QueueState: Codable {
    let mode: String
    let elapsed: Int
    let cur: Int
    let need: Int
}

struct ActiveMatchState: Codable {
    let id: Int
    let mode: String
    let status: String
    let map_name: String?
    let room_code: String?
    let secondsLeft: Int
    let acceptedCount: Int
    let totalPlayers: Int
    let iAccepted: Bool
    let isCaptain: Bool
    let isHost: Bool
    let canSubmitResult: Bool
    let myReport: String?
    let veto: VetoState?
    let teamA: [MatchRosterPlayer]
    let teamB: [MatchRosterPlayer]
}

struct VetoState: Codable {
    let turn: String?
    let myTurn: Bool?
    let pool: [String]
    let banned: [String]
    let remaining: [String]
}

struct MatchRosterPlayer: Codable, Identifiable {
    var id: String { cfId }
    let nick: String
    let cfId: String
    let elo: Int
}

struct MyTeamState: Codable {
    let id: Int
    let name: String
    let tag: String
    let elo: Int
    let wins: Int
    let losses: Int
    let members: [TeamMemberItem]
}

struct TeamMemberItem: Codable, Identifiable {
    var id: String { cf_id }
    let nickname: String
    let cf_id: String
    let elo: Int
    let role: String
}

struct DailyQuestState: Codable {
    let matches_played: Int
    let target: Int
    let claimed: Bool
}

struct BattlePassState: Codable {
    let season: Int
    let xp: Int
    let tier: Int
    let claimed: [Int]
}

struct ReferralState: Codable {
    let invited: Int
    let rewarded: Int
}

struct DuelItem: Codable, Identifiable {
    let id: Int
    let mode: String
    let incoming: Bool
    let opponent_nick: String
    let opponent_cf_id: String
    let opponent_elo: Int
}

struct CosmeticPreviewItem: Identifiable {
    let id: String
    let category: String
    let name: String
    let stars: Int
    let tier: String
}

func faceitLevel(for elo: Int) -> Int {
    let thresholds = [100, 700, 850, 1050, 1200, 1350, 1500, 1650, 1800, 2000]
    var lvl = 1
    for (i, t) in thresholds.enumerated() where elo >= t {
        lvl = i + 1
    }
    return lvl
}
