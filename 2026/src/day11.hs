import System.Environment (getArgs)
import Data.Maybe (mapMaybe)
import Data.List (foldl', sort)
import qualified Data.Map.Strict as M

data Operation
  = Add Integer
  | Sub Integer
  deriving (Show)

data Condition
  = LessThan Integer
  | GreaterThan Integer
  deriving (Show)

data Instruction = Instruction Operation (Maybe Condition)
  deriving (Show)

type Range = (Integer, Integer)

parseInstruction :: String -> Instruction
parseInstruction line =
  case words line of
    ["acc", "=", "acc", "+", x] ->
      Instruction (Add (read x)) Nothing
    ["acc", "=", x, "-", "acc"] ->
      Instruction (Sub (read x)) Nothing
    ["acc", "=", "acc", "+", x, "if", "acc", "<", y] ->
      Instruction (Add (read x)) (Just (LessThan (read y)))
    ["acc", "=", "acc", "+", x, "if", "acc", ">", y] ->
      Instruction (Add (read x)) (Just (GreaterThan (read y)))
    ["acc", "=", x, "-", "acc", "if", "acc", "<", y] ->
      Instruction (Sub (read x)) (Just (LessThan (read y)))
    ["acc", "=", x, "-", "acc", "if", "acc", ">", y] ->
      Instruction (Sub (read x)) (Just (GreaterThan (read y)))
    _ -> error $ "Unrecognized instruction: " ++ line

eval :: Operation -> Integer -> Integer
eval (Add x) acc = acc + x
eval (Sub x) acc = x - acc

checkCondition :: Maybe Condition -> Integer -> Bool
checkCondition Nothing _                  = True
checkCondition (Just (LessThan x)) acc    = acc < x
checkCondition (Just (GreaterThan x)) acc = acc > x

invertOperation :: Operation -> Range -> Range
invertOperation (Add x) (lo, hi) = (lo - x, hi - x)
invertOperation (Sub x) (lo, hi) = (x - hi, x - lo)

intersect :: Range -> Range -> Maybe Range
intersect (l1, h1) (l2, h2)
  | lo <= hi  = Just (lo, hi)
  | otherwise = Nothing
  where
    lo = max l1 l2
    hi = min h1 h2

step :: Integer -> Instruction -> Integer
step acc (Instruction op cond)
  | checkCondition cond acc = eval op acc
  | otherwise               = acc

mergeRanges :: [(Range, Integer)] -> [(Range, Integer)]
mergeRanges = go . sort
  where
    go [] = []
    go [x] = [x]
    go ((r1@(l1, h1), c1) : (r2@(l2, h2), c2) : rest)
      | r1 == r2               = go ((r1, c1 + c2) : rest)
      | c1 == c2 && l2 <= h1 + 1 = go (((l1, max h1 h2), c1) : rest)
      | otherwise              = (r1, c1) : go ((r2, c2) : rest)


stepBackRange :: Instruction -> Range -> [Range]
stepBackRange (Instruction op Nothing) r = [invertOperation op r]
stepBackRange (Instruction op (Just cond)) r =
  let (trueDomain, falseDomain) = case cond of
        LessThan y    -> ((-inf, y - 1), (y, inf))
        GreaterThan y -> ((y + 1, inf), (-inf, y))
      taken    = intersect (invertOperation op r) trueDomain
      notTaken = intersect r falseDomain
   in mapMaybe id [taken, notTaken]
  where
    inf = 10 ^ 18

stepBack :: M.Map Range Integer -> Instruction -> M.Map Range Integer
stepBack acc instr =
  let expanded =
        [ (r', count)
        | (r, count) <- M.toList acc
        , r' <- stepBackRange instr r
        ]
      combined = M.toList $ M.fromListWith (+) expanded
   in M.fromList (mergeRanges combined)

solveP1 :: [Instruction] -> Integer
solveP1 = foldl step 2026

solveP2 :: [Instruction] -> Integer
solveP2 instructions =
  let initial     = M.singleton (2026, 2026) 1
      finalRanges = foldl' stepBack initial (reverse instructions)
   in sum [count * (hi - lo + 1) | ((lo, hi), count) <- M.toList finalRanges]

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error $ "Input filename"
  let instructions = map parseInstruction (lines input)
  putStrLn $ "Part 1: " ++ show (solveP1 instructions)
  putStrLn $ "Part 2: " ++ show (solveP2 instructions)
