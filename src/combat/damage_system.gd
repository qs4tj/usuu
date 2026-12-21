extends Node
class_name DamageSystem

signal headshot_triggered(attacker, victim, fatal:bool)
signal damaged(attacker, victim, amount:float)
signal eliminated(attacker, victim)
@export_range(1.,5.,.05) var headshot_multiplier := 2.5

func hit(attacker,box,amount:float):
	if box: apply(attacker,box.unit,amount,box.is_head)

func apply(attacker,victim,base_damage:float,head:=false):
	if victim.hp<=0 or victim.protect>0 or victim.team==attacker.team: return
	var amount = base_damage*(headshot_multiplier if head else 1.)
	if victim.active>0 and victim.id in [1,5]: amount *= .26
	amount = minf(amount,victim.hp)
	victim.hp = maxf(0,victim.hp-amount)
	victim.hit = .28
	damaged.emit(attacker,victim,amount)
	if head: headshot_triggered.emit(attacker,victim,victim.hp<=0)
	if victim.hp<=0:
		attacker.kills += 1
		victim.collision_layer = 0
		victim.head_box.collision_layer = 0
		victim.body_box.collision_layer = 0
		eliminated.emit(attacker,victim)
