{-# OPTIONS_GHC -Wno-x-partial #-}
import System.Environment (getArgs)
import Data.List (sortOn, group, sort, head)

solveP1 :: [Int] -> Int
solveP1 = product . map head . take 3 . reverse . sortOn length . group . sort

solveP2 :: [Int] -> Int
solveP2 = product . map head . take 3 . sortOn length . group . sort

main :: IO ()
main = do
  args <- getArgs
  case args of
    (filename:_) -> do
      contents <- readFile filename
      let input = map read (lines contents) :: [Int]
      putStrLn $ "Part 1: " ++ show (solveP1 input)
      putStrLn $ "Part 2: " ++ show (solveP2 input)
    [] -> putStrLn "Input filename"
