extends QuestManager
class_name VillageQuestSystem

## Compatibility adapter that registers the current village quest with the
## generic QuestManager while preserving the existing scene node name.

const QUEST_ID := "quest.sanhe_market.field_request_01"
const QUEST_TITLE := "田边的求助"
const ELDER_NPC_ID := "npc.sanhe_market.market_elder"
const FIELD_KEEPER_NPC_ID := "npc.sanhe_market.field_keeper"
const SMALL_TONIC_ID := "item.consumable.small_tonic"
const REWARD_EXPERIENCE := 120
const REWARD_GOLD := 20


func _ready() -> void:
	_register_village_quest()
	super._ready()


func _register_village_quest() -> void:
	register_quest({
		"id": QUEST_ID,
		"title": QUEST_TITLE,
		"default_objective": "右键村长，了解田地里的求助。",
		"reward_text": "经验 +%d · 铜钱 +%d · 小还丹 ×2" % [REWARD_EXPERIENCE, REWARD_GOLD],
		"reward": {
			"experience": REWARD_EXPERIENCE,
			"gold": REWARD_GOLD,
			"items": [{"item_id": SMALL_TONIC_ID, "quantity": 2}],
		},
		"steps": [
			{
				"npc_id": ELDER_NPC_ID,
				"state_after": QuestState.IN_PROGRESS,
				"objective_text": "去村西田地，右键田地管事。",
				"dialogue_text": "村西的田地管事丢了三束稻种，正急着找人帮忙。去问问他发生了什么，再回来告诉我。",
			},
			{
				"npc_id": FIELD_KEEPER_NPC_ID,
				"state_after": QuestState.READY_TO_TURN_IN,
				"objective_text": "回到村长处，右键村长复命。",
				"dialogue_text": "原来是村长请来的帮手！稻种已经找回来了，请回去告诉村长一声，辛苦你了。",
			},
			{
				"npc_id": ELDER_NPC_ID,
				"state_after": QuestState.COMPLETED,
				"objective_text": "任务完成，奖励已经领取。",
				"dialogue_text": "做得好！田里的稻种总算保住了。这点酬劳请收下，往后村里还要仰仗少侠。",
			},
		],
	})
