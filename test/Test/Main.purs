module Test.Main where

import Prelude

import Data.Array (length, (!!))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Console (log)
import MarkdownIt (MdToken(..), parse)
import Test.Assert (assert', assertEqual')

main :: Effect Unit
main = do
  testEmpty
  testPlainText
  testHeading
  testBold
  testBulletList
  testFencedCode
  testCollapsible
  testLink
  testChildrenEmpty
  testAttrsEmpty
  testHidden
  log "All tests passed!"

testEmpty :: Effect Unit
testEmpty = do
  log "Test: empty string"
  assertEqual' "empty string produces no tokens"
    { actual: length (parse "")
    , expected: 0
    }

testPlainText :: Effect Unit
testPlainText = do
  log "Test: plain text"
  let tokens = parse "Hello"
  assertEqual' "plain text produces 3 tokens"
    { actual: length tokens
    , expected: 3
    }
  withIndex tokens 0 \(MdToken t) -> do
    assertEqual' "paragraph_open type" { actual: t.type, expected: "paragraph_open" }
    assertEqual' "paragraph_open tag" { actual: t.tag, expected: "p" }
    assertEqual' "paragraph_open nesting" { actual: t.nesting, expected: 1 }
  withIndex tokens 1 \(MdToken t) -> do
    assertEqual' "inline type" { actual: t.type, expected: "inline" }
    assertEqual' "inline has 1 child" { actual: length t.children, expected: 1 }
    withIndex t.children 0 \(MdToken c) -> do
      assertEqual' "text type" { actual: c.type, expected: "text" }
      assertEqual' "text content" { actual: c.content, expected: "Hello" }
  withIndex tokens 2 \(MdToken t) -> do
    assertEqual' "paragraph_close type" { actual: t.type, expected: "paragraph_close" }
    assertEqual' "paragraph_close nesting" { actual: t.nesting, expected: -1 }

testHeading :: Effect Unit
testHeading = do
  log "Test: heading"
  let tokens = parse "# Title"
  assertEqual' "heading produces 3 tokens"
    { actual: length tokens
    , expected: 3
    }
  withIndex tokens 0 \(MdToken t) -> do
    assertEqual' "heading_open type" { actual: t.type, expected: "heading_open" }
    assertEqual' "heading_open tag" { actual: t.tag, expected: "h1" }
    assertEqual' "heading_open nesting" { actual: t.nesting, expected: 1 }
  withIndex tokens 1 \(MdToken t) ->
    withIndex t.children 0 \(MdToken c) ->
      assertEqual' "heading text" { actual: c.content, expected: "Title" }
  withIndex tokens 2 \(MdToken t) -> do
    assertEqual' "heading_close type" { actual: t.type, expected: "heading_close" }
    assertEqual' "heading_close tag" { actual: t.tag, expected: "h1" }

testBold :: Effect Unit
testBold = do
  log "Test: bold"
  let tokens = parse "**bold**"
  withIndex tokens 1 \(MdToken t) -> do
    -- markdown-it produces: text(""), strong_open, text("bold"), strong_close, text("")
    assertEqual' "inline has 5 children" { actual: length t.children, expected: 5 }
    withIndex t.children 1 \(MdToken c) ->
      assertEqual' "strong_open type" { actual: c.type, expected: "strong_open" }
    withIndex t.children 2 \(MdToken c) ->
      assertEqual' "bold text" { actual: c.content, expected: "bold" }
    withIndex t.children 3 \(MdToken c) ->
      assertEqual' "strong_close type" { actual: c.type, expected: "strong_close" }

testBulletList :: Effect Unit
testBulletList = do
  log "Test: bullet list"
  let tokens = parse "- a\n- b"
  withIndex tokens 0 \(MdToken t) -> do
    assertEqual' "bullet_list_open type" { actual: t.type, expected: "bullet_list_open" }
    assertEqual' "bullet_list_open tag" { actual: t.tag, expected: "ul" }
  withIndex tokens 1 \(MdToken t) ->
    assertEqual' "list_item_open tag" { actual: t.tag, expected: "li" }

testFencedCode :: Effect Unit
testFencedCode = do
  log "Test: fenced code"
  let tokens = parse "```\ncode\n```"
  withIndex tokens 0 \(MdToken t) -> do
    assertEqual' "fence type" { actual: t.type, expected: "fence" }
    assertEqual' "fence tag" { actual: t.tag, expected: "code" }
    assertEqual' "fence content" { actual: t.content, expected: "code\n" }
    assertEqual' "fence markup" { actual: t.markup, expected: "```" }

  log "Test: fenced code with language"
  let tokensLang = parse "```js\ncode\n```"
  withIndex tokensLang 0 \(MdToken t) ->
    assertEqual' "fence info" { actual: t.info, expected: "js" }

testCollapsible :: Effect Unit
testCollapsible = do
  log "Test: collapsible (+++)"
  let tokens = parse "+++ Title\nbody\n+++"
  withIndex tokens 0 \(MdToken t) -> do
    assertEqual' "collapsible_open type" { actual: t.type, expected: "collapsible_open" }
    assertEqual' "collapsible_open tag" { actual: t.tag, expected: "details" }
    assertEqual' "collapsible_open nesting" { actual: t.nesting, expected: 1 }
  withIndex tokens 1 \(MdToken t) -> do
    assertEqual' "collapsible_summary type" { actual: t.type, expected: "collapsible_summary" }
    assertEqual' "collapsible_summary tag" { actual: t.tag, expected: "summary" }
    assertEqual' "collapsible_summary content" { actual: t.content, expected: "Title" }

  log "Test: collapsible open (++>)"
  let tokensOpen = parse "++> Title\nbody\n++>"
  withIndex tokensOpen 0 \(MdToken t) -> do
    assertEqual' "open collapsible type" { actual: t.type, expected: "collapsible_open" }
    assertEqual' "open collapsible has attrs" { actual: length t.attrs, expected: 1 }
    withIndex t.attrs 0 \a -> do
      assertEqual' "open attr key" { actual: a.key, expected: "open" }
      assertEqual' "open attr value" { actual: a.value, expected: "" }

testLink :: Effect Unit
testLink = do
  log "Test: link"
  let tokens = parse "[text](url)"
  withIndex tokens 1 \(MdToken t) -> do
    withIndex t.children 0 \(MdToken c) -> do
      assertEqual' "link_open type" { actual: c.type, expected: "link_open" }
      assertEqual' "link_open tag" { actual: c.tag, expected: "a" }
      assertEqual' "link has href attr" { actual: length c.attrs, expected: 1 }
      withIndex c.attrs 0 \a -> do
        assertEqual' "href key" { actual: a.key, expected: "href" }
        assertEqual' "href value" { actual: a.value, expected: "url" }
    withIndex t.children 1 \(MdToken c) ->
      assertEqual' "link text" { actual: c.content, expected: "text" }
    withIndex t.children 2 \(MdToken c) ->
      assertEqual' "link_close type" { actual: c.type, expected: "link_close" }

testChildrenEmpty :: Effect Unit
testChildrenEmpty = do
  log "Test: children is [] on non-inline tokens"
  let tokens = parse "Hello"
  for_ tokens \(MdToken t) ->
    case t.type of
      "inline" -> pure unit
      _ -> assertEqual' (t.type <> " children should be []")
        { actual: length t.children
        , expected: 0
        }

testAttrsEmpty :: Effect Unit
testAttrsEmpty = do
  log "Test: attrs is [] on tokens without attributes"
  let tokens = parse "Hello"
  for_ tokens \(MdToken t) ->
    assertEqual' (t.type <> " attrs should be []")
      { actual: length t.attrs
      , expected: 0
      }

testHidden :: Effect Unit
testHidden = do
  log "Test: hidden on tight list paragraphs"
  let tokens = parse "- a\n- b"
  for_ tokens \(MdToken t) ->
    case t.type of
      "paragraph_open" ->
        assert' "tight list paragraph_open should be hidden" t.hidden
      "paragraph_close" ->
        assert' "tight list paragraph_close should be hidden" t.hidden
      _ -> pure unit

-- Helpers

withIndex :: forall a. Array a -> Int -> (a -> Effect Unit) -> Effect Unit
withIndex arr idx check =
  case arr !! idx of
    Nothing -> assert' ("Expected element at index " <> show idx) false
    Just a -> check a
