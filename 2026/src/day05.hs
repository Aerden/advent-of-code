{-# LANGUAGE LambdaCase #-}
{-# OPTIONS_GHC -Wno-x-partial #-}
import System.Environment (getArgs)
import Numeric (showIntAtBase)
import Data.Char (digitToInt, intToDigit)
import Data.Containers.ListUtils (nubOrd)
import Control.Monad (replicateM)
import qualified Data.IntSet as IS

parse :: String -> Int -> Int
parse = \case
  ['*', n] -> (* digitToInt n)
  ['/', n] -> (`div` digitToInt n)
  [c, '-', '>', d] -> read . map (\r -> if r == c then d else r) . show
  "oct" -> read .flip (showIntAtBase 8 intToDigit) ""
  "bksp" -> (`div` 10)
  c -> (+ read c) . (* 10)

solveP1 :: String -> Int
solveP1 = sum . nubOrd . map (foldr ($) 0) . replicateM 3 . (map (parse . tail . init) . words)

solveP2 :: String -> Int
solveP2 input = sum . IS.toList $ bfs (IS.singleton 0) (IS.singleton 0)
  where
    buttons = map (parse . tail . init) (words input)
    bfs visited frontier
      | IS.null frontier = visited
      | otherwise =
          let next = IS.fromList
                [ y
                | x <- IS.toList frontier
                , f <- buttons
                , let y = f x
                , y < 10000
                ] `IS.difference` visited
          in bfs (IS.union visited next) next

main :: IO ()
main = do
  args <- getArgs
  case args of
    (filename:_) -> do
      input <- readFile filename
      putStrLn $ "Part 1: " ++ show (solveP1 input)
      putStrLn $ "Part 2: " ++ show (solveP2 input)
    _ -> putStrLn "Input filename"
