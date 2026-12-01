Advent of Code 2026 Day 1 Part 1
Find the three most common IDs in the input and multiply them together

The real puzzle had 8000 3 digit ids but this example uses single digits
so it finishes quickly

How it works
  1 Parse each line into a number and count it in a frequency map
  2 Check over the map three times keeping the biggest count and its ID
    then after each sweep multiply the answer by that ID and set its
    count to 0 so the next sweep finds the next most common
  3 Print the answer in decimal

Memory layout
  cell  0   i            the id being checked
  cell  1   i_copy       temp for copying i
  cell  2   cand         count of the id being checked
  cell  3   best_count   biggest count found this round
  cell  4   best_id      the id with that count
  cell  5   answer
  cells 6 to 10          a b temp flag and result for comparing
  cell  11  slots_left   how many slots the sweep still has to check
  cells 12 to 14         parse each line (12 later counts the rounds)
  from cell 15 onwards   the frequency map with 3 cells per ID
                         carry moves a countdown along to find a slot
                         markers are used so we can find the start
                         easily
                         (slot 0 keeps a 0 marker to mark the start)


Step 1 build the frequency map

read the first byte of each line
>>>>>>>>>>>>>,
[
  turn the digits up to the newline into a number
  total times 10 plus digit is the easiest way
  ----------
  [
    >++++++[<------>-]<--
    <[->>++++++++++<<]>>[-<<+>>]<<
    >[-<+>]<
    >,----------
  ]<

  move the number to slot 0 then shift it all the way to its slot
  setting markers on the way
  [->>>+<<<]>>>
  [[->>>+<<<]>>>-<<<>>>>+<]

  add 1 to that slot's count then follow the markers back to the start
  >>+<[<<<]<<<<

  read the next line
  >,
]


Step 2 find the three most common ids

set answer to 1 and run three rounds
<<<<<<<<+>>>>>>>+++
[
  each round starts with i and the best count and id at 0
  <<<<<<<<<<<<[-]>>>[-]>[-]

  check 10 slots because this example is single digits so 9 is max
  (the real three digit input needs 1000)
  >>>>>>>++++++++++
  [
    fetch slot i's count into cand
    copy i into carry0 and shift it to slot i
    <<<<<<<<<<<[->+>>>>>>>>>>>>>>+<<<<<<<<<<<<<<<]>[-<+>]<
    >>>>>>>>>>>>>>>[[->>>+<<<]>>>-<<<>>>>+<]
    copy the count into the carry so the original stays where it was
    then shift it back to the starr
    >>[-<<+>>>+<]>[-<+>]<<<
    >[<[-<<<+>>>]<<]<
    [-<<<<<<<<<<<<<+>>>>>>>>>>>>>]

    compare cand with the best count by counting copies of both
    down together and if the best runs out first then cand is bigger
    so result is set to 1
    <<<<<<<<<<<<<
    [->>>>+>>+<<<<<<]>>>>>>[-<<<<<<+>>>>>>]<<<<<<
    >[->>>>+>+<<<<<]>>>>>[-<<<<<+>>>>>]<<<<<
    >>>>>>+<<<
    [
      -
      >[->>-<<[->+<]]
      >[-<+>]
      >[>+<<<<[-]>>>-]
      +<<<
    ]
    >>>[-]<<[-]

    if cand was bigger it becomes the best count and i the best id
    >>>[<<<<<<<[-]<[->+<]>>[-]<<<<[->>>>+<<<+<]>[-<+>]<>>>>>>>>>>-]
    <<<<<<<<[-]

    move on to the next slot
    <<+>>>>>>>>>>>-
  ]

  walk out to the winning slot and set its count to 0
  so the next round skips it
  <<<<<<<[->>>>>>>>>>>+<<<<<<<+<<<<]>>>>[-<<<<+>>>>]<<<<
  >>>>>>>>>>>[[->>>+<<<]>>>-<<<>>>>+<]>>[-]<[<<<]<

  multiply the answer by the winning id then clear the round's cells
  <<<<<<<<<<[->+<]>[-<<[->+>>+<<<]>>>[-<<<+>>>]<]
  <<<[-]>[-]<<<<[-]
  >>>>>>>>>>>>-
]


Step 3 print the answer

carry it past the end of the map onto empty tape
<<<<<<<[->>>>>>>>>>+<<<<<<<<<<]>>>>>>>>>>
>>>>[<<<<[->>>+<<<]>>>>>>>]<<<<[->>>>>+<<<<<]>>>>>

divide by 10 over and over storing each digit as a character
then walk back printing them in the right order
[
  >++++++++++<[->-[>+>>]>[+[-<+>]>+>>]<<<<<]
  >[-]++++++[>++++++++<-]>>
]
<[.<<<]
++++++++++.
