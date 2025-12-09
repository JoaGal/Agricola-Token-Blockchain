FOUNDRY_PROFILE ?= default

# //* Antes de usar source .evn para cargar las variables de entorno
# //* Variables de entorno .env o export SEPOLIA_RPC_URL="..." export PRIVATE_KEY="..."

RPC_URL := $(SEPOLIA_RPC_URL)
PRIVATE_KEY := $(PRIVATE_KEY)
DEPLOY_SCRIPT := script/DeployCCNFT.s.sol:DeployCCNFT
CONTRACT_CCNFT = 0xaeff2de217419cd7575fd9cc4f8be856d52534d1
CONTRACT_BUSD  = 0xee582ef9f2f9558c6c5cd7381de31711b208b721
OWNER          = 0xa3a12e28e6f70DFdBe452d6E207356De60913D02

# Valores usados en el ejemplo
NFT_VALUE      = 100000000000000000000        # 100 BUSD con 18 decimales
MAX_TO_RAISE   = 1000000000000000000000000    # 1,000,000 BUSD
APPROVE_AMOUNT = 1000000000000000000000       # 1,000 BUSD
BUY_FEE_BPS    = 100                          # 1% (100 / 10000)
BUY_AMOUNT     = 2   

.PHONY: build test clean deploy deploy-dry anvil

build:
	forge build --profile $(FOUNDRY_PROFILE)

test:
	forge test --profile $(FOUNDRY_PROFILE) -vv

deploy-dry:
	forge script $(DEPLOY_SCRIPT) --rpc-url $(RPC_URL) --private-key $(PRIVATE_KEY)

deploy:
	forge script $(DEPLOY_SCRIPT) --rpc-url $(RPC_URL) --private-key $(PRIVATE_KEY) --broadcast

set-funds-token:
	cast send $(CONTRACT_CCNFT) "setFundsToken(address)" $(CONTRACT_BUSD) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

set-funds-collector:
	cast send $(CONTRACT_CCNFT) "setFundsCollector(address)" $(OWNER) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

set-fees-collector:
	cast send $(CONTRACT_CCNFT) "setFeesCollector(address)" $(OWNER) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 4) Máximo a recaudar
set-max-value:
	cast send $(CONTRACT_CCNFT) "setMaxValueToRaise(uint256)" $(MAX_TO_RAISE) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 5) Agregar valor válido para los NFTs
add-valid-value:
	cast send $(CONTRACT_CCNFT) "addValidValues(uint256)" $(NFT_VALUE) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 6) Fee de compra
set-buy-fee:
	cast send $(CONTRACT_CCNFT) "setBuyFee(uint16)" $(BUY_FEE_BPS) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 7) Habilitar compras
enable-buy:
	cast send $(CONTRACT_CCNFT) "setCanBuy(bool)" true --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 8) Approve en BUSD para que CCNFT pueda gastar
approve-busd:
	cast send $(CONTRACT_BUSD) "approve(address,uint256)" $(CONTRACT_CCNFT) $(APPROVE_AMOUNT) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# 9) Llamar a buy
buy-nft:
	cast send $(CONTRACT_CCNFT) "buy(uint256,uint256)" $(NFT_VALUE) $(BUY_AMOUNT) --rpc-url "$(RPC_URL)" --private-key $(PRIVATE_KEY)

# No use makefile debido a que tengo windows, use comando a comando en la terminal