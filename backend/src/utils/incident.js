function canTransitionIncident(currentStatus, nextStatus) {
    return (currentStatus === 'DA_TIEP_NHAN' && nextStatus === 'DANG_XU_LY')
        || (currentStatus === 'DANG_XU_LY' && nextStatus === 'DA_HOAN_TAT');
}

module.exports = { canTransitionIncident };
