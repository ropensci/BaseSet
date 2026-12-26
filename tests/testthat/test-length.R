test_that("test length", {
  TS <- tidySet(list(a = letters[1:5], b = letters[6]))
  expect_equal(length(TS), nSets(TS))
})

test_that("test lengths", {
  TS <- tidySet(list(A = letters[1:5], B = letters[6]))
  expect_equal(lengths(TS), c(A = 5, B = 1))
})


p <- c(0.5, 0.1, 0.3, 0.5, 0.25, 0.23)
test_that("multiply_probabilities works", {
  out <- multiply_probabilities(p, c(1, 3)) # Select 1 and 3
  expect_length(out, 1L)
  # Note the diffference from 0.3 to 0.7 on the third element
  # (1- 0.5 remains 0.5)
  expect_equal(out, prod(c(0.5, 0.9, 0.3, 0.5, 0.75, 0.77)))

  out <- multiply_probabilities(p, NULL) # Do not select anyone
  expect_length(out, 1L)
  expect_equal(out, prod(p))

  out <- multiply_probabilities(p, seq_along(p)) # Select all of them
  expect_length(out, 1L)
  expect_equal(out, prod(p))
})

test_that("length_probability works", {
  out <- length_probability(p, 2)
  expect_length(out, 1L)
  expect_equal(out, 0.34851875)

  out <- length_probability(p, 0)
  expect_length(out, 1L)
  expect_equal(out, 0.00043125)

  out <- length_probability(c(1, 0.2), 1)
  expect_length(out, 1L)
  expect_equal(out, 0.8)

  out <- length_probability(c(
    a = 0, b = 0, c = 0, d = 0,
    e = 0, f = 0.0486625612247735
  ), 1)
  expect_equal(out, 0.04866256, ignore_attr = TRUE, tolerance = 0.00001)
})

test_that("length_set works", {
  out <- length_set(p)
  expect_length(out, 7L)
  expect_equal(sum(out), 1L, tolerance = 0.00000001)

  # Just one with P > 0
  p2 <- c(a = 0, b = 0, c = 0, d = 0, e = 0, f = 0.0486625612247735)
  o2 <- length_set(p2)
  expect_equal(o2["5"], 0L, ignore_attr = TRUE)
  expect_equal(o2["2"], 0L, ignore_attr = TRUE)
  expect_true(all(o2[-c(1, 2)] == 0L))
})

test_that("union_probabilities works", {
  # 3 probabilities
  out <- union_probability(p[1:3])
  manually <- sum(p[1:3]) - prod(p[c(1, 2)]) - prod(p[c(1, 3)]) -
    prod(p[c(2, 3)]) + prod(p[1:3])
  expect_equal(out, manually)

  # 4 probabilities
  out <- union_probability(p[1:4])
  manually <- sum(p[1:4]) - prod(p[c(1, 2)]) - prod(p[c(1, 3)]) -
    prod(p[c(1, 4)]) - prod(p[c(2, 3)]) - prod(p[c(2, 4)]) -
    prod(p[c(3, 4)]) + prod(p[c(1, 2, 3)]) + prod(p[c(1, 2, 4)]) +
    prod(p[c(1, 3, 4)]) + prod(p[c(2, 3, 4)]) - prod(p[1:4])
  expect_equal(out, manually)

  # Large vector and tiny probabilities avoid underflow/cancellation and -0.0
  got_tiny <- union_probability(rep(1e-18, 1000))
  expect_lt(abs(got_tiny - 1e-15) / 1e-15, 1e-12)
  expect_equal(union_probability(rep(0.5, 1030)), 1)
  expect_equal(union_probability(c(0, 0)), 0)
  expect_equal(1 / union_probability(c(0, 0)), Inf)
  expect_equal(1 / union_probability(rep(0, 1030)), Inf)
})

test_that("length_probability and length_set handle large sets accurately", {
  # 1030 elements where choose(1030, 500) overflows to Inf
  p_1030 <- rep(0.5, 1030)
  out_1030 <- length_set(p_1030)
  expect_length(out_1030, 1031L)
  expect_equal(sum(out_1030), 1, tolerance = 1e-12)
  expect_equal(
    unname(out_1030["500"]),
    dbinom(500, 1030, 0.5),
    tolerance = 1e-12
  )
  expect_equal(
    length_probability(p_1030, 500),
    dbinom(500, 1030, 0.5),
    tolerance = 1e-12
  )

  # 729 probabilities where direct product underflows to 0
  p_729 <- rep(0.3, 729)
  out_729 <- length_set(p_729)
  expect_length(out_729, 730L)
  expect_equal(sum(out_729), 1, tolerance = 1e-12)
  ref_729 <- dbinom(0:729, 729, 0.3)
  expect_equal(
    out_729,
    stats::setNames(ref_729, as.character(0:729)),
    tolerance = 1e-12
  )
  expect_lt(abs(unname(out_729["0"]) - ref_729[1]) / ref_729[1], 1e-12)

  # Tail probability near 1 avoids catastrophic cancellation in 1 - sum(v)
  p_high <- rep(0.9, 20)
  out_high <- length_set(p_high)
  expect_gt(out_high["0"], 0)
  expect_lt(abs(unname(out_high["0"]) - 0.1^20) / 0.1^20, 1e-12)
})
