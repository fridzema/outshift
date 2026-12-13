extends SceneTree

const Career=preload("career.gd")
const Stock=preload("src/gameplay/stock.gd")
const F=preload("src/gameplay/fleet.gd")

func _initialize():
	for key in Stock.ITEMS:
		var a=Career.new()
		a.data.bag={}
		var balance=a.data.cash
		assert(a.trade(key,true) and a.trade(key,false))
		assert(a.data.cash<balance and a.data.bag.is_empty())
	for key in Stock.RECIPES:
		var a=Career.new()
		a.data.bag={"Wrench":1,"Meter":1}
		a.data.cash=5000
		var balance=a.data.cash
		for i in 50:
			for item in Stock.RECIPES[key].slice(1):assert(a.trade(item,true))
			assert(a.craft(key) and a.trade(key,false))
			assert(a.data.cash<balance and a.data.cash>=0)
			balance=a.data.cash
		print(key," 50 retail craft/resale cycles net $",balance-5000)
	var first_lap=180+250
	var buy=F.PRICES[1]+F.PARTS.factory.price
	assert(first_lap>=buy and first_lap<buy+F.PARTS.close6.price)
	var restored=buy+Stock.ITEMS.Service[2]+25
	assert(F.VALUES[1]>restored and F.VALUES[1]-restored<250)
	for i in [2,3]:assert(F.VALUES[i]<F.PRICES[i])
	print("ECONOMY PASS | starter lap $",first_lap,"  running project $",buy,"  clean restoration $",restored)
	quit()
