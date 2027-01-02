class_name CoinPanel
extends Control
## Aura Coins: what this run has earned, or the whole savings in the mall.

var amount := 0
## In a fight it shows up when coins come in, then goes away.
var fades := false
var _bump := 0.0
var _age := Hud.LINGER


func refresh(now: int, delta: float) -> void:
	_age = 0.0 if now > amount else _age + delta
	modulate.a = Hud.lingering(_age) if fades else 1.0
	if now == amount and _bump <= 0.0:
		return
	_bump = 1.0 if now != amount else maxf(0.0, _bump - delta * 5.0)
	amount = now
	queue_redraw()


func _draw() -> void:
	var tall := size.y
	var digits := str(amount)
	var wide := Look.LOUD.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tall * 0.8)).x
	draw_style_box(Look.slab(Color(Look.INK, 0.82), 0.18), Rect2(tall * 0.5, 4, wide + tall * 1.1, tall - 8))
	AuraCoins.draw_coin(self, Vector2(tall * 0.5, tall * 0.5), tall * (0.42 + 0.1 * _bump))
	Look.write(self, digits, Vector2(tall * 1.15, tall * 0.02), int(tall * 0.8), AuraCoins.GOLD.lerp(Color.WHITE, _bump), Look.LOUD)
