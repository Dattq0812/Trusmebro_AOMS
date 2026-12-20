function hasCapacity(booked, requested, capacity) {
    return Number.isInteger(booked)
        && Number.isInteger(requested)
        && Number.isInteger(capacity)
        && booked >= 0
        && requested > 0
        && capacity > 0
        && booked + requested <= capacity;
}

module.exports = { hasCapacity };
