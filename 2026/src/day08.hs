{-# OPTIONS_GHC -Wno-x-partial #-}
import System.Environment (getArgs)
import Data.List (isPrefixOf)

parse :: String -> (String, Integer, Integer)
parse raw = (seed, start, len)
  where
    ls = lines raw
    getVal prefix = drop (length prefix) . head $ filter (isPrefixOf prefix) ls
    seed = getVal "Seed: "
    start = read $ getVal "Password start: "
    len = read $ getVal "Password length: "

traceIndex :: Integer -> Integer -> Integer
traceIndex l0 index
  | index <= l0 = index
  | otherwise = traceIndex l0 prevIndex
  where
    diff = fromIntegral (index - l0) :: Double
    findStep k
      | l0 + (k - 1) * k `div` 2 >= index = findStep (k - 1)
      | l0 + k * (k + 1) `div` 2 < index  = findStep (k + 1)
      | otherwise                         = k
    n0 = ceiling ((sqrt (1 + 8 * diff) - 1) / 2) :: Integer
    n = findStep n0
    prevLen = l0 + (n - 1) * n `div` 2
    prevIndex = prevLen + 2 * n - index

solveP1 :: String -> Integer -> Integer -> String
solveP1 seed start len =
  [ seed !! fromIntegral (traceIndex l0 i - 1)
  | i <- [start .. start + len - 1]
  ]
  where
    l0 = fromIntegral (length seed)

solveP2 :: String -> Integer -> Integer -> String
solveP2 seed start len =
  [ seed !! fromIntegral (traceIndex l0 i - 1)
  | i <- [trueStart .. trueStart + len - 1]
  ]
  where
    trueStart = 100000000000000 + start
    l0 = fromIntegral (length seed)

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error $ "Input filename"
  let (seed, start, len) = parse input
  putStrLn $ "Part 1: " ++ show (solveP1 seed start len)
  putStrLn $ "Part 2: " ++ show (solveP2 seed start len)
