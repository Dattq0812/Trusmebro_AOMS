package vn.trusmebro.aoms.admin.ui;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.google.android.material.tabs.TabLayout;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.databinding.FragmentApartmentTabsBinding;

/** The same complex seen three ways: by apartment, by the people living there or by building. */
public class ApartmentTabsFragment extends Fragment {
    private FragmentApartmentTabsBinding binding;

    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        binding = FragmentApartmentTabsBinding.inflate(inflater, container, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle state) {
        if (state == null) {
            mo(0);
        } else {
            // The child fragment restores itself; only the selected tab has to follow.
            binding.tabs.selectTab(binding.tabs.getTabAt(state.getInt("tab")));
        }
        binding.tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override
            public void onTabSelected(TabLayout.Tab tab) {
                mo(tab.getPosition());
            }

            @Override
            public void onTabUnselected(TabLayout.Tab tab) {
            }

            @Override
            public void onTabReselected(TabLayout.Tab tab) {
            }
        });
    }

    private void mo(int tab) {
        getChildFragmentManager().beginTransaction()
                .replace(R.id.khungTab, tab == 0 ? new ApartmentsFragment()
                        : tab == 1 ? new ResidentsFragment() : tab == 2 ? new BuildingsFragment() : new ContractsFragment())
                .commit();
    }

    @Override
    public void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        if (binding != null) {
            outState.putInt("tab", binding.tabs.getSelectedTabPosition());
        }
    }

    @Override
    public void onDestroyView() {
        super.onDestroyView();
        binding = null;
    }
}
