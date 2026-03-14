module MarkdownIt
  ( MdAttr
  , MdToken(..)
  , parse
  ) where

type MdAttr =
  { key :: String
  , value :: String
  }

newtype MdToken = MdToken
  { type :: String
  , tag :: String
  , nesting :: Int
  , content :: String
  , children :: Array MdToken
  , markup :: String
  , info :: String
  , attrs :: Array MdAttr
  , hidden :: Boolean
  }

foreign import _parse :: String -> Array MdToken

parse :: String -> Array MdToken
parse = _parse
