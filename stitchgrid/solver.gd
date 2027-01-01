extends RefCounted
## Line logic: what one row or column's clue says about its squares, given
## what is already known. A square is -1 when unknown, 0 when empty and 1
## when stitched. Stitchgrid uses it to say whether a picture can be solved
## without guessing, and for hints that point at the next step rather than
## give the answer away.


## The lengths of the runs of stitched squares along a line of 0s and 1s.
static func runs(line: Array) -> Array:
	var out := []
	var run := 0
	for v in line:
		if v == 1:
			run += 1
		elif run > 0:
			out.append(run)
			run = 0
	if run > 0:
		out.append(run)
	return out


## Every square of `cells` that the clue decides, filled in. An empty array
## when no arrangement of the clue fits what is known.
static func line(clue: Array, cells: Array) -> Array:
	var n := cells.size()
	var k := clue.size()
	var zeros := [0]
	for c in cells:
		zeros.append(zeros[-1] + (1 if c == 0 else 0))
	var ones := [0]
	for c in cells:
		ones.append(ones[-1] + (1 if c == 1 else 0))
	# fits[j][i]: runs j.. fit in squares i.. (i may be n + 1 past a gap).
	var fits := []
	for j in k + 1:
		var row := []
		row.resize(n + 2)
		row.fill(false)
		fits.append(row)
	for i in range(n + 1, -1, -1):
		fits[k][i] = i >= n or ones[n] - ones[i] == 0
	for j in range(k - 1, -1, -1):
		var size: int = clue[j]
		for i in range(n, -1, -1):
			var ok := false
			if i < n and cells[i] != 1 and fits[j][i + 1]:
				ok = true
			if not ok and i + size <= n and zeros[i + size] - zeros[i] == 0:
				if i + size == n:
					ok = j + 1 == k
				elif cells[i + size] != 1:
					ok = fits[j + 1][i + size + 1]
			fits[j][i] = ok
	if not fits[0][0]:
		return []
	var reach := []
	for j in k + 1:
		var row := []
		row.resize(n + 2)
		row.fill(false)
		reach.append(row)
	reach[0][0] = true
	var can_fill := []
	can_fill.resize(n)
	can_fill.fill(false)
	var can_empty := can_fill.duplicate()
	for i in n:
		for j in k + 1:
			if not reach[j][i] or not fits[j][i]:
				continue
			if cells[i] != 1 and fits[j][i + 1]:
				can_empty[i] = true
				reach[j][i + 1] = true
			if j < k:
				var size: int = clue[j]
				if i + size <= n and zeros[i + size] - zeros[i] == 0:
					var placed := false
					if i + size == n:
						placed = j + 1 == k
					elif cells[i + size] != 1 and fits[j + 1][i + size + 1]:
						placed = true
						can_empty[i + size] = true
						reach[j + 1][i + size + 1] = true
					if placed:
						for p in range(i, i + size):
							can_fill[p] = true
	var out := cells.duplicate()
	for p in n:
		if can_fill[p] and not can_empty[p]:
			out[p] = 1
		elif can_empty[p] and not can_fill[p]:
			out[p] = 0
	return out


static func row_of(grid: Array, across: int, y: int) -> Array:
	return grid.slice(y * across, (y + 1) * across)


static func column_of(grid: Array, across: int, x: int) -> Array:
	var out := []
	for i in range(x, grid.size(), across):
		out.append(grid[i])
	return out


## Line logic over the whole grid until nothing more follows. Gives back
## the grid as far as it gets, or [] when the clues contradict what is known.
static func solve(rows: Array, columns: Array, known: Array = []) -> Array:
	var across := columns.size()
	var down := rows.size()
	var grid := known.duplicate() if known.size() == across * down else []
	if grid.is_empty():
		grid.resize(across * down)
		grid.fill(-1)
	var changed := true
	while changed:
		changed = false
		for y in down:
			var now := row_of(grid, across, y)
			var after := line(rows[y], now)
			if after.is_empty():
				return []
			if after != now:
				changed = true
				for x in across:
					grid[y * across + x] = after[x]
		for x in across:
			var now := column_of(grid, across, x)
			var after := line(columns[x], now)
			if after.is_empty():
				return []
			if after != now:
				changed = true
				for y in down:
					grid[y * across + x] = after[y]
	return grid


## Whether line logic alone reaches the whole picture, which also means it
## has only one answer.
static func fair(rows: Array, columns: Array) -> bool:
	var grid := solve(rows, columns)
	return not grid.is_empty() and not grid.has(-1)


## The next step from what is known: the first row or column that can tell
## you something new, and one square it decides. {} when nothing follows.
static func next_step(rows: Array, columns: Array, known: Array) -> Dictionary:
	var across := columns.size()
	for pass_columns in [false, true]:
		var count: int = across if pass_columns else rows.size()
		for i in count:
			var now := column_of(known, across, i) if pass_columns else row_of(known, across, i)
			var after := line(columns[i] if pass_columns else rows[i], now)
			if after.is_empty():
				continue
			for p in now.size():
				if now[p] == -1 and after[p] != -1:
					var square := Vector2i(i, p) if pass_columns else Vector2i(p, i)
					return {"column": pass_columns, "line": i, "square": square, "value": after[p]}
	return {}
