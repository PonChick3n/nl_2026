module Main where

import Data.Array (listArray, (!))
import System.Environment (getArgs)

countWays :: String -> String -> String -> Integer
countWays a b t
  | length a + length b /= length t = 0
  | otherwise = ways 0 0
  where
    n = length a
    m = length b

    ways :: Int -> Int -> Integer
    ways i j
      | i == n && j == m = 1
      | otherwise = takeA + takeB
      where
        c = t !! (i + j)
        takeA = if i < n && a !! i == c then remembered (i + 1) j else 0
        takeB = if j < m && b !! j == c then remembered i (j + 1) else 0

    table = listArray ((0, 0), (n, m)) [ways i j | i <- [0 .. n], j <- [0 .. m]]
    remembered i j = table ! (i, j)

check :: (String, String, String) -> IO ()
check (a, b, t) =
  putStrLn (a ++ " + " ++ b ++ " -> " ++ t ++ " : " ++ show (countWays a b t))

main :: IO ()
main = do
  args <- getArgs
  case args of
    [a, b, t] -> check (a, b, t)
    _ -> mapM_ check
      [ ("abc", "def", "adbecf")
      , ("aa", "aa", "aaaa")
      , ("aab", "axy", "aaxaby")
      , ("aab", "axy", "abaaxy")
      , ("ab", "cd", "abcde")
      , (replicate 20 'a', replicate 20 'a', replicate 40 'a')
      ]
