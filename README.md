### https://sha257sum.website

like `sha256sum` but not quite! a totally normal completely necessary cli tool that starts off standard sha-256 and then subjects your input to 35 sequential rounds of cryptographic torment to arbitrarily boost the number lines of code :)
## how it works
we start with a standard, manually coded sha-256 compression function which handles the initial hashing. the data is then passed through 35 `super stupid processing blocks` which each
- sha-256 hash the current buffer
- reverse the last 8 characters of the resulting hex digest 
- convert the modified hex string to bytes and interleave sequentially with one of ten massive absurdly named salt blocks

after surviving 35 rounds of this recursive salt-interleaved nightmare the final buffer is hashed one last time, the last 8 characters are reversed again, and the final hex string is returned to the user!

## howto port
we are porting `sha257sum` to as many languages as possible and would love your help
- find an open issue
- work on your port (see an example in `sha257/` for the logic)
- write a test
- make a pull request
- ???
- non-profit } foss actually :) {

## usage example: an empty file named kevin
`cd sha257 && touch kevin && sha257sum.py -f kevin`

`03a66566cea01a239282ab1fa8f7cd5def0e6a471083b37cbf2f606c201d873e`

## usage example: the string "kevin"
`cd sha257 && sha257sum.py "kevin"`

`9ff58826adebeefe6377551831bd45896f940d828b37d5f04d79a6897e1b7382`

## ports and howto (run)
see [docs/howto.md](docs/howto.md) for how to run all 75 implementations in `sha257/` (both string and file modes).
