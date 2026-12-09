import System.Environment (getArgs)
import Data.Array.Unboxed (UArray, Array, listArray, array, bounds, inRange, indices, assocs, (!))
import Data.Bits (Bits, (.&.), (.|.), complement, shiftL, popCount, countTrailingZeros)
import Data.Ix (Ix)
import Data.List (elemIndex, find)
import Data.Maybe (fromJust, mapMaybe)
import qualified Data.Map.Strict as M

newtype Mask = Mask Int
  deriving (Eq, Ord, Bits)

data Dir = N | E | S | W
  deriving (Eq, Ord, Enum, Bounded, Ix)

type Pos   = (Int, Int)
type Board = UArray Pos Int

allDirs :: [Dir]
allDirs = [minBound .. maxBound]

opposite :: Dir -> Dir
opposite N = S
opposite S = N
opposite E = W
opposite W = E

step :: Pos -> Dir -> Pos
step (x, y) N = (x, y - 1)
step (x, y) E = (x + 1, y)
step (x, y) S = (x, y + 1)
step (x, y) W = (x - 1, y)

wall :: Int
wall = 1 `shiftL` 6

shapes :: String
shapes = "|-F7LJ#"

charToMask :: Char -> Int
charToMask '.' = wall - 1
charToMask c   = maybe wall (1 `shiftL`) (lookup c (zip shapes [0..]))

links :: Array Dir Int
links = listArray (N, W) $ map encode ["|LJ", "-FL", "|F7", "-7J"]
  where
    encode = sum . map charToMask

cost :: UArray Int Int
cost = listArray (0, 5) [2, 3, 5, 7, 11, 13]

parse :: [String] -> Board
parse [] = error "Empty input"
parse rows@(r:_) =
  array ((0, 0), (w - 1, h - 1))
    [ ((x, y), charToMask ch)
    | (y, row) <- zip [0..] rows
    , (x, ch)  <- zip [0..] row
    ]
  where
    w = length r
    h = length rows

cellAt :: Board -> Pos -> Int
cellAt b p
  | inRange (bounds b) p = b ! p
  | otherwise            = wall

revise :: Board -> Pos -> Int
revise b p = foldl applyDir (b ! p) allDirs
  where
    applyDir dom d =
      let n    = cellAt b (step p d)
          back = links ! opposite d
          l    = links ! d
          req  = if n .&. back /= 0 then l else 0
          forb = if n .&. complement back /= 0 then complement l else 0
      in dom .&. (req .|. forb)

fixpoint :: Eq a => (a -> a) -> a -> a
fixpoint f x
  | x == x'   = x
  | otherwise = fixpoint f x'
  where x' = f x

propagate :: Board -> Board
propagate = fixpoint $ \b ->
  array (bounds b) [ (p, revise b p) | p <- indices b ]

score :: Board -> Int
score b = sum
  [ (cost ! countTrailingZeros d) * (1 + y + 1000 * x)
  | ((x, y), d) <- assocs b
  , popCount d == 1 && d /= wall
  ]

openDirs :: Board -> Pos -> [Dir]
openDirs b p =
  [ d
  | d <- allDirs
  , let dVal = b ! p
  , dVal /= wall && (dVal .&. complement (links ! d)) == 0
  ]

isDeadEnd :: Board -> Pos -> Bool
isDeadEnd b p = length (openDirs b p) == 1

traceEnd :: Board -> Pos -> Pos
traceEnd b start = go start start
  where
    go prev cur =
      case find (/= prev) (map (step cur) (openDirs b cur)) of
        Nothing  -> cur
        Just nxt -> if isDeadEnd b nxt then nxt else go cur nxt

prune :: Board -> Board
prune b = array (bounds b) [ (p, applyCut p d) | (p, d) <- assocs b ]
  where
    cuts = M.fromList $ mapMaybe makeCut (filter (isDeadEnd b) (indices b))
    makeCut a =
      let e = traceEnd b a
      in (\d -> (a, d)) <$> find (\d -> step a d == e) allDirs
    applyCut p dom =
      case M.lookup p cuts of
        Just d  -> dom .&. complement (links ! d)
        Nothing -> dom

solveP1 :: Board -> Int
solveP1 = score . propagate

solveP2 :: Board -> Int
solveP2 = score . fixpoint (propagate . prune) . propagate

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error $ "Input filename"
  let board = parse (lines input)
  putStrLn $ "Part 1: " ++ show (solveP1 board)
  putStrLn $ "Part 2: " ++ show (solveP2 board)
