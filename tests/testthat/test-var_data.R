rmat <- function(T = 50, p = 2) matrix(rnorm(T * p), T, p)

test_that("single matrix is coerced to length-1 list", {
  vd <- new_var_data(rmat(), rmat(), rmat())
  expect_s3_class(vd, "var_data")
  expect_equal(vd$n_subjects, 1L)
  expect_true(is.list(vd$empirical))
})

test_that("list input gives correct subject count", {
  vd <- new_var_data(list(rmat(), rmat()), list(rmat(), rmat()), list(rmat(), rmat()))
  expect_equal(vd$n_subjects, 2L)
  expect_equal(vd$n_vars, 2L)
})

test_that("var_names default to V1, V2, ...", {
  vd <- new_var_data(rmat(), rmat(), rmat())
  expect_equal(vd$var_names, c("V1", "V2"))
})

test_that("custom var_names are stored", {
  vd <- new_var_data(rmat(), rmat(), rmat(), var_names = c("A", "B"))
  expect_equal(vd$var_names, c("A", "B"))
})

test_that("simulated defaults to NULL", {
  vd <- new_var_data(rmat(), rmat(), rmat())
  expect_null(vd$simulated)
})

test_that("simulated is stored when provided", {
  vd <- new_var_data(rmat(), rmat(), rmat(), simulated = rmat())
  expect_length(vd$simulated, 1L)
})

test_that("wrong var_names length errors", {
  expect_error(
    new_var_data(rmat(), rmat(), rmat(), var_names = "X"),
    "var_names"
  )
})

test_that("mismatched column count in predicted errors", {
  expect_error(
    new_var_data(rmat(p = 2), rmat(p = 3), rmat(p = 2)),
    "dimensions"
  )
})

test_that("mismatched row count in residuals errors", {
  expect_error(
    new_var_data(rmat(T = 50), rmat(T = 50), rmat(T = 40)),
    "dimensions"
  )
})

test_that("mismatched subject count in simulated errors", {
  expect_error(
    new_var_data(
      list(rmat(), rmat()), list(rmat(), rmat()), list(rmat(), rmat()),
      simulated = list(rmat())
    ),
    "simulated"
  )
})

test_that("non-matrix non-list input to empirical errors", {
  expect_error(
    new_var_data(as.data.frame(rmat()), rmat(), rmat()),
    "numeric matrix"
  )
})

test_that("subject count mismatch in predicted errors", {
  expect_error(
    new_var_data(
      empirical = list(rmat(), rmat()),
      predicted = list(rmat()),         # 1 subject vs 2
      residuals = list(rmat(), rmat())
    ),
    "predicted"
  )
})

test_that("dimension mismatch within simulated subjects errors", {
  expect_error(
    new_var_data(
      empirical = list(rmat(), rmat()),
      predicted = list(rmat(), rmat()),
      residuals = list(rmat(), rmat()),
      simulated = list(rmat(), rmat(p = 3))  # subject 2 wrong columns
    ),
    "simulated"
  )
})

test_that("print method outputs var_data header", {
  vd <- new_var_data(rmat(), rmat(), rmat(), var_names = c("X", "Y"))
  expect_output(print(vd), "<var_data>")
  expect_output(print(vd), "X, Y")
})

test_that("time defaults to NULL", {
  expect_null(new_var_data(rmat(), rmat(), rmat())$time)
})

test_that("time vector is coerced to length-1 list", {
  vd <- new_var_data(rmat(), rmat(), rmat(), time = 1:50 / 2)
  expect_equal(vd$time, list(1:50 / 2))
})

test_that("time list supports subjects of different length", {
  m <- list(rmat(T = 50), rmat(T = 40))
  vd <- new_var_data(m, m, m, time = list(1:50, 1:40))
  expect_length(vd$time, 2L)
})

test_that("tied times are allowed", {
  m <- rmat(T = 3)
  expect_equal(new_var_data(m, m, m, time = c(1, 1, 2))$time, list(c(1, 1, 2)))
})

test_that("invalid time errors", {
  m <- rmat(T = 3)
  expect_error(new_var_data(m, m, m, time = c("a", "b", "c")), "numeric vector")
  expect_error(new_var_data(m, m, m, time = 1:2), "one value per row")
  expect_error(new_var_data(m, m, m, time = c(1, 3, 2)), "sorted")
  expect_error(new_var_data(m, m, m, time = c(1, NA, 3)), "missing or infinite")
  expect_error(new_var_data(m, m, m, time = matrix(1:3, 1)), "numeric vector")
  expect_error(new_var_data(m, m, m, time = Sys.Date() + 1:3), "as.numeric")
  expect_error(
    new_var_data(list(m, m), list(m, m), list(m, m), time = list(1:3)),
    "number of subjects"
  )
})
