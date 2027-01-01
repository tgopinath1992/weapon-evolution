class_name BTMonetization
extends RefCounted
## Provider interface for opt-in rewards and purchases. The default provider
## offers nothing, so games show no ad or shop controls until one is approved.

func is_reward_available(_placement: String) -> bool:
	return false

## Calls on_done(true) only when the player earned the reward.
func show_reward(_placement: String, on_done: Callable) -> void:
	on_done.call(false)

func products() -> Array:
	return []
