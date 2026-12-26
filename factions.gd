extends RefCounted

# Main tank family of each country on the world map (first version, by game design).
# Codes not listed here use the western family.
const EASTERN := "RUS BLR UKR KAZ KGZ TJK TKM UZB ARM AZE GEO SRB BIH MKD CHN PRK MNG VNM LAO KHM MMR IND PAK BGD NPL AFG SYR IRQ IRN YEM DZA LBY SDN SDS ETH ERI SOM AGO MOZ ZMB ZWE TZA UGA RWA BDI COD COG CAF TCD NER MLI BFA GIN MRT NAM CUB VEN NIC PER"

static func eastern(code: String) -> bool:
	return code in EASTERN.split(" ")

static func tank_name(code: String) -> String:
	return "T-72B3" if eastern(code) else "M1A2"
